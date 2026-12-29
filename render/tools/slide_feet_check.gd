extends SceneTree
## A thrown body's drawn feet against the ground the mesh really draws under him, every frame of a slide (Rendering, 2026-12-22): Combat's throw (a full
## hold of the right stick, let go at the top stage) through the game's own main, on open ground, both ways.
##   his feet as drawn: his view's own place, less the planet's bend;
##   the ground as drawn: the triangle of the pane's own mesh at that place (DrawnGround).
## Passes when no frame of a slide is more than BAR units off either way, and the drawn ground never moves under him by more than JUMP units a tick beyond the match's own:
## on it to the unit, he would still be shaken by ground that jumps. Beyond: past where the match's ground went, or the other way. Drawn ground that moves less than the match's (an old trench
## whose fine tile isn't made yet, which he crosses as if it were filled) doesn't shake him, and is counted apart.
## And the trench World cuts behind him: each piece is in the ground drawn, in every view that shows its place, within LATE ticks of the match's cutting it; and a tile that starts as a draft
## (RenderTileField._draft) neither moves the ground beside the trench as it comes nor turns whole while a view looks at it.
##   godot --headless --path . --script res://render/tools/slide_feet_check.gd [-- --tiers=1,2,3,4 --spots=3 --dirs=down,toward --hz=60 --split --slow --all --stand=150 --holes --undo --ko --freeze --no-lift --old-cut --bury]
## What a late tile does is counted apart, neither passed nor failed, until the planets' ground comes from files (the EP, 2026-12-28): a jump with a tile wider than the finest under him before or after
## it, or a stand-in for one (a draft), and a piece of trench missing where only such a tile is drawn. A jump from finest to finest and a piece missing in a tile that can hold it are faults, as ever. So
## are feet off the ground, on any tile: he stands on what is drawn, however wide it is.
## --stand: how long both stand there first, in ticks (the tiles come round at the least fill in ten seconds or so; a throw right after a long flight finds the ground coarse).
## --hz: frames a second (60 draws a whole tick behind, a faster screen in between). --slow: play's least fill slice and no frame room. --all: a line a frame.
## --holes: thrown out of the hole the entrance left him in (World's baked start on planet 7), both ways, where the throw plows through the hole's side with its line under the ground: --spots, --from
## and the open ground's places are not used. With it --bury must fail: he's drawn at the match's own height there, inside the bank, as he was until 2026-12-22.
## --undo: --after=16 ticks after he was let go the throw is taken back, as when the other PC's release turns out not to have happened (NetSnapshot, the network play's own), and the same ticks are run again with
## the stick still held: the ground its trench had cut must be back within BACK frames, and he on the ground where he stands. With --old-cut and --slow it shows what the re-bakes alone take.
## --ko: the knockout comes as he touches down (SimDamage.ko with him already flying, as a finisher's does), and the match-over card stops the match while he slides or after:
## every piece of the trench must be drawn then but the one under him, which waits for the tick that never comes.
## --freeze: the match is stopped on the very tick he comes to rest, as by a pause or the match-over card: World's trench ends in a slope of up to eight pieces in that one tick, and they must be there.
## --no-lift: his feet at the height the match has him at, whatever ground is drawn: it must fail.
## --old-cut: the trench read with the rest of the marks, by the tiles' own re-bakes, and no drafts (as it was until 2026-12-22): with --slow it must fail.

const BAR: float = 5.0
const JUMP: float = 10.0   # ... and how much further than the match's own ground the drawn one may move under him in a tick (the EP, 2026-12-22)
const BORDER: float = 30.0  # ... and the most it may differ from one tile to the next where the fill hasn't made the next one's ground as fine yet, a copy counting as the tile it was copied from (the slowest fill, two views)
const LATE: int = 3        # ... and the ticks a piece of trench may be missing from the ground drawn (the EP, 2026-12-22)
const BACK: int = 1        # ... and the frames a trench taken back may still be seen (the EP, 2026-12-22: the same frame)
const BESIDE: float = 1.0  # ... and how much the ground beside it may move as its tile comes
const SPOTS: Array = [[23200.0, 1.0], [26400.0, -1.0], [87120.0, 1.0], [90320.0, -1.0], [98560.0, 1.0], [101600.0, -1.0]]   # throw_probe.gd's own open spots on planet 7 at medium

const DrawnGround = preload("res://render/tools/drawn_ground.gd")

var main: Node
var opt := {"tiers": "1,2,3,4", "spots": "3", "dirs": "down", "hz": "60", "from": "0", "stand": "150", "after": "16"}
var has := {}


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


## The level the ground drawn at d really comes from: a draft's is a wider tile's, copied, maybe more than once.
static func _ground_from(tf, d: Vector3, L: int) -> int:
	while L > 0 and tf._drafts.has(RenderTileField.key_at(d, L)):
		L = int(tf._draft_of[RenderTileField.key_at(d, L)])
	return L


func _word(dir: int, start: bool, release: bool, held: bool, lvl: int) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = dir
	i.rsLevel = lvl
	return i


func _frame(w: SimIntent) -> void:
	main.host.film_in = [w, SimIntent.new()]
	main.frame(1.0 / float(opt.hz))
	if not main.host.loading() and main.host.S != null and trench_on:
		_trench_frame()


var worst: float = 0.0
var n_all: int = 0
var n_over: int = 0
var trench_on: bool = false
var had: int = 0                # the marks there were a frame ago
var open_: Array = []           # trench pieces not seen in every view yet: [direction, the tick it came (or came into a view), its depth]
var n_pieces: int = 0
var n_in_bowl: int = 0         # ... of them, those a newer crater had taken already
var new_most: int = 0          # the most marks that came in a frame since he was let go (--ko)
var ko0: int = 0
var new_now: int = 0           # ... and in the last frame
var n_late: int = 0             # those missing for more than LATE ticks
var late_most: int = 0
var dug_: Array = []            # every piece of this throw's trench: [its middle and a place beside it either way, the ground drawn there a frame ago less any trench, the tick it came]
var moved_most: float = 0.0     # the most that ground moved in a frame, and when
var moved_at: String = "none"
var n_moved: int = 0
var drafts := {}                # draft tiles in view a frame ago
var n_beside: int = 0           # drafts that moved the ground beside the trench as they came, or turned whole in view
var n_hang: int = 0            # things left standing over the trench
var n_took: int = 0            # ... and those it took
var hung_t: int = -1
var hung_: Dictionary = {}     # ... each: [the first tick it hung there, the last]
var beside_most: float = 0.0
var n_drafts: int = 0
var n_border: int = 0           # steps onto a tile whose points are wider or finer apart than those of the tile he came off: a place he slides over, not ground that moved. Said, and each within BORDER
var border_most: float = 0.0
var late_hops: int = 0          # ground that jumped under him with a late tile on one side of it, and the most
var late_hop: float = 0.0
var late_pieces: int = 0        # ... and pieces of trench missing where no tile that can hold one is drawn
var feet_said: int = 0


const FINEST: String = "level 4, whole"
var n_moved_whole: int = 0      # steps of the ground by the trench with the finest tile whole before and after


## The finest tile there is at d, in words: its level, and whose ground it carries if it's a stand-in.
static func _tile_there(tf, d: Vector3) -> String:
	for L in range(RenderTileField.LEVELS - 1, -1, -1):
		if tf._layer.has(RenderTileField.key_at(d, L)):
			var from: int = _ground_from(tf, d, L)
			return "level %d, whole" % L if from == L else "level %d, a stand-in with level %d's ground" % [L, from]
	return "none"


## Is the ground drawn at d the finest there is, made whole? (level: the tile's that's drawn there)
static func _whole(tf, d: Vector3, level: int) -> bool:
	return level >= RenderTileField.LEVELS - 1 and not tf._drafts.has(RenderTileField.key_at(d, level))
var held_up: int = 0            # frames of a slide on which the match itself had him over its ground by more than BAR, and the most: said, not a fault of the picture's
var held_most: float = 0.0


## The panes on show.
func _panes() -> Array:
	if main.split_view == null:
		return [main.pane]
	var out: Array = []
	var lf = main.split_view.last_frame
	for k in range(main.panes.size()):
		if main.panes[k] != null and main.panes[k]._tiles != null and (lf == null or k >= lf.active.size() or bool(lf.active[k])):
			out.append(main.panes[k])
	return out


## How deep the match's trenches are at a place: a crater newer than a trench takes it with it (WorldStore._sum, WorldTrench.grooveKept). A beam's burn there is no trench.
func _dug_now(S: SimState, d: Vector3) -> float:
	var g: float = 0.0
	var R: float = main.pane.planet.tile_field.R
	for k in range(int(S.storeN)):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_TRENCH:
			g = minf(g, WorldStore._trench(S, o, d.x, d.y, d.z, R))
		elif int(S.store[o]) == WorldStore.KIND_CRATER and WorldTrench.cutsFromFloor():
			g *= WorldTrench.grooveKept(minf((d - Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3])).length() * R / float(S.store[o + 4]), 1.0))
	return -g


## The trench this frame: which pieces the drawn ground has, and what the drafts did to the ground beside it.
func _trench_frame() -> void:
	var S: SimState = main.host.S
	var tf = main.pane.planet.tile_field
	for k in range(had, int(S.storeN)):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_TRENCH:
			var c: Vector3 = (Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3]) + Vector3(S.store[o + 4], S.store[o + 5], S.store[o + 6])).normalized()
			var deep: float = _dug_now(S, c)   # how deep the match has it now: the pieces to come dig it further
			n_in_bowl += 1 if deep < 1.0 and WorldStore.trenchAt(S, c.x, c.y, c.z) < -11.0 else 0
			open_.append([c, -1, deep])
			n_pieces += 1
			var away: Vector3 = c.cross(Vector3(S.store[o + 4], S.store[o + 5], S.store[o + 6]) - Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3])).normalized() * (1.2 * float(S.store[o + 8]) / float(tf.R))
			dug_.append([[c, (c + away).normalized(), (c - away).normalized()], [NAN, NAN, NAN], main.host.ticks, ["", "", ""]])
	new_now = int(S.storeN) - had
	new_most = maxi(new_most, new_now)
	had = int(S.storeN)
	var left: Array = []
	for e in open_:
		var shows: bool = false
		var there: bool = true
		var wide: bool = true    # every view that misses it draws a tile too wide to hold it
		var lvls: Array = []
		for pw in _panes():
			var tg = pw._tiles
			if absf(atan2(e[0].dot(tg._hd), e[0].dot(tg._pv))) * float(tg._reff) > pw.cam_rig.half_width(1280.0):
				continue
			var m: Array = DrawnGround.at(S, pw, tg, tf, e[0])
			if m.is_empty():
				continue
			shows = true
			tf.height_at(e[0])
			var holds: bool = int(m[1]) >= RenderLook.TILE_GROOVE_LEVEL
			var has_it: bool = holds and tf.dug_there() >= 0.85 * float(e[2]) - 10.0   # (a shallow end between two of the tile's points shows as less)
			there = there and has_it
			wide = wide and (has_it or not holds)
			lvls.append(int(m[1]))
		if not shows:
			e[1] = -1
			left.append(e)
			continue
		if int(e[1]) < 0:
			e[1] = main.host.ticks
			e[2] = _dug_now(S, e[0])   # (one of an older slide, come into view: a crater may have taken it since)
		var late: int = main.host.ticks - int(e[1])
		late_most = maxi(late_most, late)
		if there:
			continue
		if late > LATE:
			if wide:   # said once
				late_pieces += 1
			else:
				n_late += 1
			print("    a piece of trench not drawn %d ticks after it came: %s (level %s drawn there, %.0f deep, the ground %.0f high)" % [late, "the tile is late" if wide else "FAULT, the tile is there", lvls, float(e[2]), tf.height_at(e[0])])
			continue
		left.append(e)
	open_ = left
	for e in dug_:
		var seen: bool = _panes().any(func(pw) -> bool: return absf(atan2(e[0][0].dot(pw._tiles._hd), e[0][0].dot(pw._tiles._pv))) * float(pw._tiles._reff) <= pw.cam_rig.half_width(1280.0))
		for q in range(3):
			var h: float = tf.height_at(e[0][q]) + tf.dug_there() if seen else NAN   # with no trench in it: another cut beside this one, or over it, isn't the tile's doing
			var by: float = absf(h - float(e[1][q]))
			var tile: String = _tile_there(tf, e[0][q]) if seen else ""
			if by > JUMP:   # (false of a NAN)
				n_moved += 1
				var fault: bool = tile == FINEST and String(e[3][q]) == FINEST
				if fault:
					n_moved_whole += 1
				if n_moved <= 24:
					print("    %sthe ground %s the trench moved by %.1f in a frame at tick %d, %d after its piece came: the tile there %s before, %s now; he is %.0f from it" % ["FAULT, finest to finest: " if fault else "a late tile: ", "under" if q == 0 else "beside", by, main.host.ticks, main.host.ticks - int(e[2]), e[3][q], tile,
						(tf.dir_at(S.fighters[1].x, S.fighters[1].z, S.frame) - (e[0][q] as Vector3)).length() * float(tf.R)])
			e[3][q] = tile
			if by > moved_most:
				moved_most = by
				moved_at = "%s it, tick %d, %d after it came" % ["under" if q == 0 else "beside", main.host.ticks, main.host.ticks - int(e[2])]
			e[1][q] = h
	for k in drafts:
		if tf._layer.has(k) and not tf._drafts.has(k) and drafts[k]:
			n_beside += 1
			print("    a draft turned whole in view at tick %d" % main.host.ticks)
	var now := {}
	for k in tf._drafts:
		now[k] = tf._looked_at(k)
		if drafts.has(k):
			continue
		n_drafts += 1
		# as it comes: its ground less its grooves against what the finest wider tile holds there less that one's, at its own points
		var L: int = (int(k) >> 3) & 7
		var lay: int = int(tf._layer[k])
		var hs: PackedFloat32Array = tf._hs[lay]
		var gs: PackedFloat32Array = tf._gs[lay]
		var most: float = 0.0
		for b in range(2, 26, 3):
			for a in range(2, 26, 3):
				var d: Vector3 = RenderTileField.node_dir(int(k) & 7, RenderTileField.level_n(L), (int(k) >> 6) & 511, (int(k) >> 15) & 511, a - 1, b - 1)
				var up: float = tf.height_at(d, L - 1)
				up += tf.dug_there()
				var here: float = hs[b * RenderTileField.TEX + a] - (gs[b * RenderTileField.TEX + a] if not gs.is_empty() else 0.0)
				most = maxf(most, absf(here - up))
		beside_most = maxf(beside_most, most)
		if most > BESIDE:
			n_beside += 1
			print("    a draft at level %d moved the ground beside the trench by %.1f as it came" % [L, most])
	drafts = now


func _throw(x: float, d: float, tier: int, what: String) -> void:
	var S: SimState = main.host.S
	if has.has("holes"):
		while S.intro != null and S.intro.left > 0:
			_frame(SimIntent.new())
		x = SimWrap.wrap(S.fighters[1].x - d * 58.0)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(int(opt.stand)):   # both stand at the spot while the camera and the tiles come round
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
	_plant(S, D.x, d)
	var dead1: int = _dead()
	var dir: int = {"toward": SimStrikeRead.RIGHT if d > 0.0 else SimStrikeRead.LEFT, "down": SimStrikeRead.DOWN}[what]
	var held: int = 0
	var top: int = 0
	var last: int = -1
	var w: SimIntent = null
	var sent := false
	var go := false
	var snap: NetSnapshot = null   # --undo: the match as it was before he was let go, and the word it's run again with
	var snap_tick: int = 0
	var hold: SimIntent = null
	for _k in range(1200):
		if main.host.ticks != last:   # one word a tick, however many frames it takes
			last = main.host.ticks
			if go:
				w = SimIntent.new()
			elif top >= 6 or held >= 300:
				if has.has("undo"):
					snap = NetSnapshot.take(S)
					snap_tick = S.tick
					hold = _word(dir, false, false, true, int(DirStick._reader().level_at(held)))
					dead0 = _dead()
				w = _word(dir, false, true, false, int(DirStick._reader().level_at(held)))
				if has.has("ko") or has.has("freeze"):
					ko0 = n_pieces
					new_most = 0
				go = true
			else:
				w = _word(dir, held == 0, false, true, int(DirStick._reader().level_at(held)))
				held += 1
			A.ki = 100.0
			if not go and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
				top += 1
		_frame(w)
		if D.state == "launched":
			sent = true
			break
	if not sent:
		print("VOID tier %d %s at x %.0f: never sent (%s)" % [tier, what, x, D.state])
		n_over += 1
		return
	var n: int = 0
	var over: int = 0
	var most := [0.0, 0.0, 0.0, 0.0, 0.0]   # the worst: all told, the mesh, the lookup, the pose, and below
	var said: String = ""
	var after: int = 0
	var was: Dictionary = {}   # pane -> [tick, the drawn ground less the match's: as drawn, with no hold, against the match's of that very tick]
	var hop: float = 0.0       # the most the drawn ground moved under him in a tick beyond the match's
	var hops: int = 0
	var hops_bare: int = 0
	var short: float = 0.0     # ... and the most it fell short of the match's
	var shorts: int = 0
	var hops_now: int = 0
	var under0: float = NAN
	var under1: float = NAN
	var under_t: int = -1
	var slid0: bool = false
	var slid1: bool = false
	var slid_t: int = -1
	var jumps: Array = []
	var hop_at: int = 0
	for _k in range(1200):
		_frame(SimIntent.new())
		if main.host.loading() or S != main.host.S:
			break
		if main.host.ticks != under_t:
			under_t = main.host.ticks
			under0 = under1
			under1 = WorldTerrain.groundY(S, D.x, D.z)
		# A frame is judged when he slid through the whole of the tick he is drawn in: on a slide's first tick he is still drawn coming down, over the ground as he should be.
		var now_slides: bool = D.state == "launched" and D.slide > 0.0
		if main.host.ticks != slid_t:
			slid0 = slid1
			slid1 = now_slides
			slid_t = main.host.ticks
		var sliding: bool = slid0 and slid1
		if has.has("ko") and sliding and not SimCore.ended(S):
			SimDamage.ko(S, D, A)
		if snap != null and sliding and S.tick - snap_tick >= int(opt.after):
			_undo(S, snap, hold, tier, what)
			return
		if has.has("freeze") and D.state != "launched":
			main.host.paused = true
			break
		if D.state != "launched":
			after += 1
			if after > 40:
				break
		var a: float = main.host.alpha()
		var wx: float = main.host.fighter_x(1, a)
		var pose: Vector3 = main.host.fighter_pose(1, a)
		var z: float = main.host.fighter_z(1, a)
		var lf = main.split_view.last_frame if main.split_view != null else null
		if trench_on and main.host.ticks != hung_t:
			hung_t = main.host.ticks
			_hanging(S, main.pane.planet.tile_field.dir_at(wx, z, S.frame))
		for k in range(main.panes.size() if main.split_view != null else 1):
			var pw = main.panes[k] if main.split_view != null else main.pane
			if pw == null or pw._tiles == null or (lf != null and k < lf.active.size() and not bool(lf.active[k])):
				continue
			var vx: float = SimWrap.sdx(pw.view_cam_x, wx)
			if absf(vx) > pw.cam_rig.half_width(1280.0) + WorldTrench.BH:   # a body height past the picture's edge, near or far: none of him is in it
				continue
			var tg = pw._tiles
			var tf = pw.planet.tile_field
			var dd: Vector3 = DrawnGround.under(pw, tg, wx, z)
			var mesh: Array = DrawnGround.at(S, pw, tg, tf, dd)
			if mesh.is_empty() and not sliding:
				continue   # flying past the last tile drawn
			if mesh.is_empty():
				print("VOID tier %d: no drawn tile under him at tick %d" % [tier, main.host.ticks])
				n_over += 1
				continue
			var feet: float = DrawnGround.feet(pw, 1, wx, z) if not has.has("no-lift") else pose.y
			# Over a crest, still counted as sliding, the match can hold him above its own ground (trench.json plow: his line drops no faster than half its run): the picture shows him that much over, and only that.
			var over_own: float = maxf(pose.y - lerpf(under0, under1, a), 0.0) if not is_nan(under0) else 0.0
			var gap: float = feet - float(mesh[0]) - over_own
			if sliding and over_own > BAR:
				held_up += 1
				held_most = maxf(held_most, over_own)
			var lvl: int = -1
			for L in [4, 3, 2, 1, 0]:
				if tf.has(RenderTileField.key_at(dd, L)):
					lvl = L
					break
			var fine: float = tf.height_at(dd) + DrawnGround.laid(S, pw, tg, dd)
			var g_there: float = WorldTerrain.groundY(S, wx, z)
			var lift: float = feet - pose.y
			var gA: float = fine - float(mesh[0])
			var gB: float = lift - (fine - g_there)
			var gC: float = pose.y - g_there
			if has.has("all"):
				print("    t%d a%.2f pane %d %s v %.0f | he is %.0f ahead of his picture | his y %.1f ground %.1f, drawn y %.1f, ground there now %.1f | feet %.1f, drawn ground %.1f (level %d, finest %d; rebakes %d, wanted %d) | GAP %+.1f = mesh %+.1f, lookup %+.1f, pose %+.1f, with no foreground hold %+.1f" % [main.host.ticks, a, k,
					"SLIDE" if sliding else String(D.state), D.slide if sliding else 0.0, absf(SimWrap.sdx(wx, D.x)), D.y, WorldTerrain.groundY(S, D.x, D.z), pose.y, g_there, feet, mesh[0], mesh[1], lvl, tf._rebake.size(), tf._wanted.size(), gap, gA, gB, gC, feet - float(mesh[3])])
			if not sliding:
				continue
			# How much further than the match's own ground the drawn one moved under him since the tick before. The match's: under him at the moment he is drawn at, between his last two
			# ticks (under0, under1: this check's own reads). Also with no foreground hold, and against the match's ground of right now at the drawn place, where a trench cut
			# this tick is already open though he is still drawn on his way to it.
			var g_drawn: float = lerpf(under0, under1, a)
			var rel: Array = [float(mesh[0]) - g_drawn, float(mesh[3]) - g_drawn, float(mesh[0]) - g_there]
			if is_nan(g_drawn):
				continue
			if was.has(k) and int(was[k][0]) == main.host.ticks - 1:
				var dg: float = g_drawn - float(was[k][7])
				var dd_y: float = rel[0] - float(was[k][1]) + dg
				var off: float = absf(rel[0] - float(was[k][1]))
				var jh: float = maxf(maxf(dd_y - maxf(dg, 0.0), minf(dg, 0.0) - dd_y), 0.0)
				if off > jh + 0.01 and off > JUMP:
					shorts += 1
				short = maxf(short, off - jh)
				var both: int = maxi(int(was[k][4]), int(mesh[1]))
				var from: int = _ground_from(tf, dd, int(mesh[1]))
				if jh > JUMP and jh <= BORDER and int(was[k][9]) != from and RenderTileField.key_at(was[k][8], both) != RenderTileField.key_at(dd, both):
					n_border += 1
					border_most = maxf(border_most, jh)
					jh = 0.0
				jumps.append(jh)
				var late_tile: bool = not (_whole(tf, dd, int(mesh[1])) and bool(was[k][10]))
				if jh > JUMP:
					if late_tile:
						late_hops += 1
						late_hop = maxf(late_hop, jh)
					else:
						hops += 1
					print("    " + ("a late tile: " if late_tile else "FAULT, finest to finest: ") + "jump at tick %d, pane %d, %.0f u/s: the drawn ground moved %+.1f, the match's %+.1f; less the match's %.1f to %.1f (no hold %.1f to %.1f), level %d to %d, bowls %.1f to %.1f, %.0f units across, marks %d to %d" % [main.host.ticks, k, D.slide, dd_y, dg,
						was[k][1], rel[0], was[k][2], rel[1], was[k][4], mesh[1], was[k][5], DrawnGround.laid(S, pw, tg, dd), D.z, was[k][6], S.storeN])
				if absf(rel[1] - float(was[k][2])) > JUMP:
					hops_bare += 1
				if absf(rel[2] - float(was[k][3])) > JUMP:
					hops_now += 1
				if jh > hop:
					hop = jh
					hop_at = main.host.ticks
			if not was.has(k) or int(was[k][0]) != main.host.ticks:
				was[k] = [main.host.ticks, rel[0], rel[1], rel[2], mesh[1], DrawnGround.laid(S, pw, tg, dd), S.storeN, g_drawn, dd, _ground_from(tf, dd, int(mesh[1])), _whole(tf, dd, int(mesh[1]))]
			n += 1
			if absf(gap) > BAR:
				over += 1
				if feet_said < 40:   # (what his lift was worked out from: RenderTileGround.body_lift)
					feet_said += 1
					var g_own: float = main.host.ground_under(1, a)
					print("    FAULT, feet %+.1f off at tick %d, pane %d, %s ground: drawn %.1f, the match's %.1f, the one his lift is reckoned from %.1f, he at %.1f, water's top %.1f; lifted %+.1f, body_lift says %+.1f, the table %+.1f; roof %.2f" % [gap, main.host.ticks, k,
						"finest" if _whole(tf, dd, int(mesh[1])) else "late (level %d)" % int(mesh[1]), float(mesh[0]), g_there, g_own, pose.y, tf.water_top(dd), lift, tg.body_lift(S, wx, pose.y, z, g_own), tf.lift(wx, pose.y, z), pw._roof_lift(S, 1, pose.y)])
			if absf(gap) > absf(most[0]):
				most[0] = gap
				said = "tick %d, %.0f u/s, level %d: mesh %+.1f, lookup %+.1f, pose %+.1f" % [main.host.ticks, D.slide, mesh[1], gA, gB, gC]
			most[1] = gA if absf(gA) > absf(most[1]) else most[1]
			most[2] = gB if absf(gB) > absf(most[2]) else most[2]
			most[3] = gC if absf(gC) > absf(most[3]) else most[3]
	n_took += _dead() - dead1
	for k in hung_:
		if int(hung_[k][1]) - int(hung_[k][0]) >= LATE:
			n_hang += 1
	hung_.clear()
	n_all += n
	n_over += over + hops
	worst = maxf(worst, absf(most[0]))
	print("%s tier %d %s at x %.0f: %d frames of sliding, %d more than %.0f units off, the worst %+.1f (%s) | worst of each: mesh %+.1f, lookup %+.1f, pose %+.1f | the drawn ground moves under him by up to %.1f a tick more than the match's (tick %d): more than %.0f on %d of %d (%d with no foreground hold, %d against the match's ground of that very tick); it moved up to %.1f less than the match's, more than that on %d" % ["none" if n == 0 else ("ok  " if over == 0 and hops == 0 else "FAIL"), tier, what, x, n, over, BAR, most[0], said, most[1], most[2], most[3], hop, hop_at, JUMP, hops, jumps.size(), hops_bare, hops_now, short, shorts])
	if has.has("ko") or has.has("freeze"):
		var at_stop: int = new_now
		for _k in range(60):
			_frame(SimIntent.new())
		var shown: int = open_.filter(func(e) -> bool: return int(e[1]) >= 0).size()
		var bad: bool = not (SimCore.ended(S) or main.host.paused) or n_pieces == ko0 or shown > 1
		n_over += 1 if bad else 0
		print("%s tier %d %s: the match %s, %s a second after: %d pieces of trench, up to %d marks in a frame%s; %d in view and not drawn (at most the one under him), %d out of view" % ["FAIL" if bad else "ok  ", tier, what, "over" if SimCore.ended(S) else "stopped on the tick he came to rest", "held still" if main.host.paused else "running", n_pieces - ko0, new_most, " and %d on that tick" % at_stop if has.has("freeze") else "", shown, open_.size() - shown])
		main.host.paused = false


var dead0: int = 0   # --undo: the things grooves and craters had taken before he was let go


func _dead() -> int:
	var n: int = 0
	for on in main.pane.planet.tile_field._stand_by.values():
		n += on.filter(func(e: Array) -> bool: return int(e[1]) < 0).size()
	return n


## --undo: the throw taken back and the same ticks run again without it, then frame by frame: how long the ground keeps the trench that never was.
func _undo(S: SimState, snap: NetSnapshot, hold: SimIntent, tier: int, what: String) -> void:
	var gone: Array = []
	var mark0: int = int(snap.root.storeN)
	for k in range(mark0, int(S.storeN)):
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_TRENCH:
			gone.append((Vector3(S.store[o + 1], S.store[o + 2], S.store[o + 3]) + Vector3(S.store[o + 4], S.store[o + 5], S.store[o + 6])).normalized())
	var tf = main.pane.planet.tile_field
	var deep: float = 0.0
	for c in gone:
		tf.height_at(c)
		deep = maxf(deep, tf.dug_there())
	var ahead: int = S.tick - snap.tick
	var took: int = _dead() - dead0
	NetSnapshot.restore(S, snap)
	open_.clear()   # (they never were)
	dug_.clear()
	had = mark0
	for _k in range(ahead):
		SimCore.step(S, [hold, SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	var last: int = -1
	var left: float = 0.0
	var off: float = 0.0
	var first: Array = []      # the ground there as it came back, and how far it still went from that as its tiles were read again
	var under: Array = []      # ... and the wider tile's there, which holds no groove
	var came: float = 0.0
	var after: float = 0.0
	var missing: int = 0
	for q in range(240):
		_frame(hold)
		var now: float = 0.0
		for c in gone:
			tf.height_at(c)
			now = maxf(now, tf.dug_there() + WorldStore.trenchAt(S, c.x, c.y, c.z))
			if q == 0:
				first.append(tf.height_at(c))
				under.append(tf.height_at(c, RenderLook.TILE_GROOVE_LEVEL - 1))
			var i: int = gone.find(c)
			var went: float = tf.height_at(c) - float(first[i])
			var wide: float = tf.height_at(c, RenderLook.TILE_GROOVE_LEVEL - 1) - float(under[i])
			if absf(went) > 1.0 and absf(went - wide) <= 1.0:   # the wider ground a draft was copied from came, and the draft with it: no groove is in that one, so it isn't a trench left open
				came = maxf(came, absf(went))
			else:
				after = maxf(after, absf(went))
		if q == 0:
			missing = _dead() - dead0
		if now > 1.0:
			last = q
			left = maxf(left, now)
		var D = S.fighters[1]
		var a: float = main.host.alpha()
		var wx: float = main.host.fighter_x(1, a)
		var z: float = main.host.fighter_z(1, a)
		for pw in _panes():
			if q == 0 or absf(SimWrap.sdx(pw.view_cam_x, wx)) > pw.cam_rig.half_width(1280.0) or D.state == "launched":
				continue   # (the first picture is still drawn from the tick before)
			var m: Array = DrawnGround.at(S, pw, pw._tiles, tf, DrawnGround.under(pw, pw._tiles, wx, z))
			if not m.is_empty():
				off = maxf(off, absf(DrawnGround.feet(pw, 1, wx, z) - float(m[0])))
	n_all += 1
	var bad: bool = gone.is_empty() or deep < 5.0 or last + 1 > BACK or off > BAR or after > 1.0 or missing > 0 or took <= 0
	n_over += 1 if bad else 0
	print("%s tier %d %s: a throw taken back after %d ticks: %d pieces of trench, %.0f deep as drawn; still seen for %d frames (at most %d), %.1f deep; the ground moved %.2f after that (%.2f where a wider tile came); of %d things it took %d are still gone; his feet %.1f off the drawn ground at most" % ["FAIL" if bad else "ok  ", tier, what, ahead, gone.size(), deep, last + 1, BACK, left, after, came, took, missing, off])


## Things for the trench to take, set out along his way: a headless run has none of the game's own there (its renderer hands back every plant's place as x 0, so all of them stand on one spot).
func _plant(S: SimState, x: float, d: float) -> void:
	var tf = main.pane.planet.tile_field
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = 3 * 130
	var n: int = 0
	for i in range(130):
		for z in [-60.0, 0.0, 60.0]:
			var xw: float = SimWrap.wrap(x + d * 50.0 * float(i))
			var at: Vector3 = tf.dir_at(xw, z, S.frame)
			if trench_on and WorldStore.parts(S, at.x, at.y, at.z)[1] < -0.5:
				continue   # (an earlier throw's trench: nothing grows there, and a match sets its plants out before anything is dug)
			var e: Array = [mm, n, xw, z, at]
			tf._standing.append(e)
			var on: int = RenderTileField.key_at(at, RenderLook.TILE_GROOVE_LEVEL)
			if not tf._stand_by.has(on):
				tf._stand_by[on] = []
			tf._stand_by[on].append(e)
			n += 1


## The cover, trees and props near him that still stand where a groove was cut deep: they hang in the air over it. A fault once one has for LATE ticks.
func _hanging(S: SimState, at: Vector3) -> void:
	var tf = main.pane.planet.tile_field
	for e in tf._standing:
		if int(e[1]) < 0:
			continue
		var d: Vector3 = e[4]
		if d.dot(at) < 0.9981 or WorldStore.parts(S, d.x, d.y, d.z)[1] >= -6.0 * RenderLook.WS:
			continue
		var k: String = "%s %d" % [(e[0] as MultiMesh).get_instance_id(), e[1]]
		hung_[k] = [hung_[k][0] if hung_.has(k) else main.host.ticks, main.host.ticks]


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true   # the fill on the work clock: the same every run, whatever the machine
	if has.has("slow"):
		RenderTileField.steady_slice = RenderLook.TILE_FILL_US
		RenderTileField.steady_room = false
	if has.has("split"):
		main.split_view = SplitView.new()
		main.add_child(main.split_view)
		main.split_view.attach(main)
	trench_on = FileAccess.file_exists("res://data/biomes/trench.json") and bool(JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/trench.json")).get("enabled", false))
	RenderTileField.old_cut = has.has("old-cut")
	RenderTileGround.above = not has.has("bury")
	print("World's trench by force: %s; %s Hz, %s, %s" % ["on" if trench_on else "off", opt.hz, "split" if has.has("split") else "one view", "the slowest fill" if has.has("slow") else "a capture's fill"])
	for what in str(opt.dirs).split(","):
		for t in str(opt.tiers).split(","):
			for way in ([1.0, -1.0] if has.has("holes") else [0.0]):   # (a new match for each throw out of the holes)
				var su: Dictionary = {"horde": false, "intro": "skip" if way != 0.0 else false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"}
				if way != 0.0:
					su.merge(main._start_part(su))
				main.start_match(7, {"p1": false, "p2": false}, su)
				while main.host.loading():
					main.frame(1.0 / 60.0)
				had = int(main.host.S.storeN)
				open_.clear()
				dug_.clear()
				drafts.clear()
				if way != 0.0:
					_throw(0.0, way, int(t), what)
					continue
				for k in range(int(opt.from), mini(int(opt.from) + int(opt.spots), SPOTS.size())):
					_throw(float(SPOTS[k][0]), float(SPOTS[k][1]), int(t), what)
	n_over += n_late + n_beside + n_hang + n_moved_whole
	if trench_on and not has.has("undo") and n_pieces > 100 and n_took == 0:
		n_over += 1
		print("FAIL the trench took nothing that stood in its way")
	if trench_on:
		print("the trench: %d pieces, the last of them drawn %d ticks after it came, %d later than %d; %d drafts, the ground beside moved by %.2f at most as one came, %d faults; it took %d things, %d left standing over it; under it or beside it the ground drawn, less the trench itself, moved by %.1f in a frame at most (%s), %d times more than %.0f" % [n_pieces, late_most, n_late, LATE, n_drafts, beside_most, n_beside, n_took, n_hang, moved_most, moved_at, n_moved, JUMP])
	print("%s %d frames of sliding, %d faults (feet more than %.0f units off the drawn ground, the worst %.1f, the ground jumping under him, the trench late, or a thing left standing over it)" % ["ok  " if n_over == 0 and n_all > 0 else "FAIL", n_all, n_over, BAR, worst])
	if late_hops + late_pieces > 0:
		print("LATE TILES, neither passed nor failed until the planets' ground comes from files: the ground jumped under him %d times (%.1f at most), %d pieces of trench missing where only a tile too wide for one was drawn" % [late_hops, late_hop, late_pieces])
	if n_in_bowl > 0:
		print("note: %d pieces were gone in the match as well: a newer crater took them" % n_in_bowl)
	if held_up > 0:
		print("note: on %d of these frames the match itself held him over its own ground, by up to %.0f units; the picture shows him there" % [held_up, held_most])
	if n_border > 0:
		print("note: %d steps of up to %.0f units as he crossed onto a tile of wider or finer points (at most %.0f each)" % [n_border, border_most, BORDER])
	print("slide feet check %s" % ("passed" if n_over == 0 and n_all > 0 else "FAILED"))
	quit(0 if n_over == 0 and n_all > 0 else 1)
