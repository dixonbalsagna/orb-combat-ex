extends SceneTree
## One height a body, a view, a frame (docs/rendering/one-height.md): the drawn ground under a body is worked out once in each view, for its feet and its shadow, from the craters that can touch it, and is
## the very number it was. A Pile-On both pads play, in two views, with a crater dug beside the first of them every DIG ticks until more than thirty lie round them:
##   1. same: under every body drawn, and at places all round the first, the height is the same number, bit for bit, as with every crater tried at every corner (RenderTileGround.one_height off);
##   2. near craters: at a good part of those places a crater does reach the ground, and at some of them several do: the row above has something to be wrong about;
##   3. once: no view works out more heights in a frame than it has bodies that ask for one (their feet and their shadow at one place);
##   4. unseen: a body skipped as off the screen is off it: its middle, its head and its feet;
##   godot --headless --path . --script res://render/tools/body_height_check.gd [-- --as-before] [-- --few-craters]
## --as-before: every height worked out as it was: row 3 must fail. --few-craters: the last crater that reaches a place is left out: row 1 must fail.
## The last line is "BODY HEIGHT: N check(s) failed".

const TICKS: int = 1500
const DIG: int = 40
const DIGS: int = 34
const APART: float = 2600.0   # how far apart the two are put at the start of every other stretch of 240 ticks, so that the picture is split whatever the match's settings: it may open only for players this far from each other

var main: Node
var failed: int = 0
var as_before: bool = false
var few: bool = false


func _initialize() -> void:
	as_before = OS.get_cmdline_user_args().has("--as-before")
	few = OS.get_cmdline_user_args().has("--few-craters")
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	failed += 0 if cond else 1
	print(("ok   " if cond else "FAIL ") + what)


func _pad(t: int, way: float) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	i.mx = way if (t / 240) % 2 == 0 else -way   # the players part and meet
	if t % 50 == 0:
		i.heavy = true
	elif t % 8 == 0:
		i.light = true
	return i


## The height at a planet direction with every crater tried at every corner, and as the game asks it now; and how many craters reach the place.
func _both(S: SimState, tg: RenderTileGround, d: Vector3) -> Array:
	RenderTileGround.one_height = false
	var was: float = tg.surface_at(S, d)
	RenderTileGround.one_height = true
	var now: float = tg.surface_at(S, d)
	var n: int = 0
	var got = tg.mat.get_shader_parameter("cb_n")
	for k in range(int(got) if got != null else 0):
		var a: Vector4 = tg._cb_a[k]
		if (d - Vector3(a.x, a.y, a.z)).length() * tg._reff < a.w * (1.0 + WorldCrater.RIM_OUT):
			n += 1
	if few and n > 0 and not is_nan(now):   # the control: one of the craters that reach it left out of the short list
		var keep: PackedInt32Array = tg._reach_k.duplicate()
		var k: int = keep[keep.size() - 1]
		now -= _bowl_alone(tg, d, k)
	RenderTileGround.one_height = not as_before
	return [was, now, n]


func _bowl_alone(tg: RenderTileGround, d: Vector3, k: int) -> float:
	tg._reach_k = PackedInt32Array([k])
	tg._in_surface = true
	var h: float = tg._bowls_drawn(d)
	tg._in_surface = false
	return h


func _run() -> void:
	await process_frame
	RenderTileField.steady_fill = true
	var sv := SplitView.new()
	main.split_view = sv
	main.add_child(sv)
	sv.attach(main)
	main.start_match(4, {"p1": false, "p2": false}, {"horde": true, "intro": "skip"})
	var S: SimState = main.host.S
	RenderTileGround.one_height = not as_before
	var looked: int = 0
	var bare: int = 0
	var differ: int = 0
	var worst: float = 0.0
	var first: String = ""
	var touched: int = 0
	var several: int = 0
	var most: int = 0            # heights worked out in a view in a frame, over the bodies that may ask
	var over: int = 0
	var loose_most: int = 0      # ... and heights the effects asked for in a view in a frame
	var loose_all: int = 0
	var frames: int = 0
	var twos: int = 0
	var skipped: int = 0
	var wrong_skip: int = 0
	var dug: int = 0
	for t in range(TICKS):
		main.host.film_in = [_pad(t, 1.0), _pad(t + 4, -1.0)]
		if t >= 60 and t % DIG == 0 and dug < DIGS:
			var at: Vector3 = main.pane._tiles.field.dir_at(SimWrap.wrap(float(S.fighters[0].x) + 90.0 * float(dug % 7 - 3)), 40.0 * float(dug % 3 - 1), S.frame)
			WorldStore.add(S, at.x, at.y, at.z, 90.0 + 20.0 * float(dug % 5), 40.0, 0.2, 1.0, 0, 0, S.T, 0, -1)
			dug += 1
		if (t / 240) % 2 == 1 and absf(SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)) < APART:
			S.fighters[1].x = SimWrap.wrap(float(S.fighters[0].x) + APART)
		var before: Dictionary = {}
		for pw in main.panes:
			if pw._tiles != null:
				before[pw] = [pw._tiles.surface_reads, pw.ground_asks]
		main.frame(1.0 / 60.0)
		if S.horde.over != 0:
			break
		var drawn: int = 0
		for pw in main.panes:
			if pw._tiles == null or not pw.is_visible_in_tree():
				continue
			drawn += 1
			var tg: RenderTileGround = pw._tiles
			var asks: int = pw.other_views.size()
			for i in range(S.fighters.size()):
				asks += 0 if main.host.away(i) else 1
			if before.has(pw):
				frames += 1
				var loose: int = pw.ground_asks - int(before[pw][1])      # what the effects asked for: pieces of a blow, debris (PaneWorld.ground_drawn)
				loose_most = maxi(loose_most, loose)
				loose_all += loose
				var n: int = tg.surface_reads - int(before[pw][0]) - loose
				most = maxi(most, n - asks)
				over += int(n > asks)
			for i in range(S.fighters.size()):
				var v: FighterView = pw.fighter_views[i]
				if main.host.away(i) or not v.visible:
					continue
				var half: float = pw.cam_rig.half_width(pw.get_viewport().get_visible_rect().size.x, v.depth - pw.focus_z)
				if absf(v.position.x) > half * RenderLook.OTHER_VIEW_MARGIN + RenderLook.OTHER_VIEW_PAD:
					skipped += 1
					for up in [0.0, 0.5, 1.0]:
						var p: Vector3 = v.global_position + Vector3(0.0, up * FighterView.HEIGHT, 0.0)
						if not pw.cam_rig.is_position_behind(p) and pw.get_viewport().get_visible_rect().has_point(pw.cam_rig.unproject_position(p)):
							wrong_skip += 1
					continue
				var places: Array = [Vector2(main.host.fighter_x(i, main.host.alpha()), v.depth)]
				if i == 0 and t % 5 == 0:
					for q in range(24):
						places.append(Vector2(SimWrap.wrap(places[0].x + 45.0 * (float(q) - 11.5)), 60.0 * float(q % 5 - 2)))
				for p in places:
					var b: Array = _both(S, tg, tg.under(p.x, p.y))
					if is_nan(b[0]) and is_nan(b[1]):
						bare += 1   # no ground is drawn there, either way
						continue
					looked += 1
					touched += int(int(b[2]) > 0)
					several += int(int(b[2]) > 1)
					if b[0] != b[1]:
						differ += 1
						if is_nan(b[0]) or is_nan(b[1]) or absf(b[0] - b[1]) > worst:
							worst = absf(b[0] - b[1]) if not (is_nan(b[0]) or is_nan(b[1])) else INF
							first = "tick %d, slot %d, x %.1f, depth %.1f: %s before, %s now, %d craters there" % [main.host.ticks, i, p.x, p.y, b[0], b[1], b[2]]
		twos += int(drawn > 1)
	_ok(looked > 2000 and twos > 500 and differ == 0, "same: %d places looked at in two views (%d frames; %d more have no ground drawn), %d of them another height%s" % [looked, twos, bare, differ, ", worst by %s: %s" % [worst, first] if differ > 0 else ""])
	_ok(touched > looked / 10 and several > 50, "near craters: a crater reaches the ground at %d of them, more than one at %d (%d dug)" % [touched, several, dug])
	_ok(frames > 500 and over == 0, "once: over %d views drawn, %d worked out more heights than they had bodies (at most %d too many)" % [frames, over, maxi(most, 0)])
	# (One a view until 29 December. Landed earth now reads its height again within 40 pictures, so that it follows ground that is dug under it: 1.11 a view here.
	# The bar was raised to 1.15 after that count, by the Executive Producer; the 12 in one picture is the limit that keeps a picture from being slow, and it stands.)
	_ok(float(loose_all) <= 1.15 * float(frames) and loose_most <= 12, "the effects ask for few: %d heights over %d views, at most %d in one (no more than 1.15 a view on the whole, 12 in one)" % [loose_all, frames, loose_most])
	_ok(wrong_skip == 0, "unseen: %d bodies passed over as off the screen, %d of their points on it" % [skipped, wrong_skip])
	print("BODY HEIGHT: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)
