extends SceneTree
## run_calm check (docs/rendering/pending/run-calm-always/): the game's main scene, headless, plays a Pile-On with a run in it and a fight one on one with a hard throw in it, and reads what the materials are really given, every frame:
## 1. with Reduce flashing on, the switch on and calm_town on, the ground, its cover, the trees and the tile ground wear RenderLook.RUN_CALM, in a Pile-On RUN_CALM_PILE, from the first frame to the last: it never comes or goes, and the palette says which grounds are sand;
## 2. of a tree only the wood of RenderCoverMeshes.CALM_WOODS takes it, from its foot and less the higher; a crown, a palm and burnt wood never. The waterline is RenderLook.RUN_CALM_SHORE all that time, and WATER_FOAM without the calm;
## 3. the houses and the sky never get any; but in a Pile-On, and only there, a house keeps RenderLook.RUN_CALM_HOUSE of its colour from the first frame to the last, the pieces that come off it too, and its lit panes keep all of theirs;
## 4. through a throw the plants and the rocks go one way: none lights up at the blow and sinks again as the view gets fast (it did in the first cut, 2026-12-26);
## 5. there is none with Reduce flashing off, with the switch off or without calm_town;
## 6. the sim is the same with the switch on and off.
##   godot --headless --path . --script res://render/tools/run_calm_check.gd
## --blink: it goes out for one frame of the throw: row 1 must fail one on one.
## --bare: the trees get none and the waterline stays white: the rows about them must fail.
## Exits 0 when every check passes.

const SENT: int = 420   # the tick of the hard throw, one on one

var main: Node
var bad: int = 0
var blink: bool = false
var bare: bool = false


func _initialize() -> void:
	blink = OS.get_cmdline_user_args().has("--blink")
	bare = OS.get_cmdline_user_args().has("--bare")
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _say(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		bad += 1


## The shares a material is given, sand's as .y: 0 when it has never been sent any, -1 when there is no such material.
func _share(m: ShaderMaterial) -> Vector2:
	if m == null:
		return -Vector2.ONE
	var v = m.get_shader_parameter("calm_pace")
	return Vector2.ZERO if v == null else Vector2(v)


## A match of so many ticks for two players, who come together first. In a Pile-On both run the same way from tick 460 to 760; one on one the second is sent off hard at tick SENT.
func _play(ticks: int, horde: bool, switch_on: bool, reduce: bool, town: bool = true) -> Dictionary:
	main.ui_hud.opts["reduce_flashing"] = reduce
	main.start_match(12345, {"p1": false, "p2": false}, {"horde": horde, "planet": 7, "touch": 3})
	RenderSeeThrough.calm = town
	RenderSeeThrough.run = switch_on
	var pw: PaneWorld = main.pane
	var P: PlanetView = pw.planet
	var S: SimState = main.host.S
	var out: Dictionary = {"least": 9.0 * Vector2.ONE, "most": Vector2.ZERO, "stray": 0, "tree": Vector4(9.0, 9.0, 0.0, 0.0), "shore": [], "house": Vector2(9.0, 0.0), "piece": Vector2(9.0, 0.0), "held": 0, "asked": 0, "sum": "", "low": [], "fast": [], "pace": 0.0}
	var at: float = pw.view_cam_x
	for t in range(ticks):
		var i := SimIntent.new()
		var k := SimIntent.new()
		var gap: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)
		i.mx = 1.0 if horde and t >= 460 and t < 760 else 0.0
		k.mx = i.mx if absf(gap) < 160.0 or t >= 400 else -signf(gap)
		main.host.film_in = [i, k]
		if t == SENT and not horde:
			var f = S.fighters[1]
			f.state = "launched"
			f.launchT = 1.0
			f.vx = 3000.0
			f.vy = 1200.0
		RenderSeeThrough.run = switch_on and not (blink and t == SENT + 10)
		main.frame(1.0 / 60.0)
		for m in [P._terrain_mat, P._cover_mat] + ([pw._tiles.mat] if pw._tiles != null else []):
			out.least = out.least.min(_share(m))
			out.most = out.most.max(_share(m))
		if bare:
			P._tree_mat.set_shader_parameter("calm_pace", Vector2.ZERO)
			P._water_mat.set_shader_parameter("shore_line", RenderLook.WATER_FOAM)
		var w: Vector2 = _share(P._tree_mat)
		out.tree = Vector4(minf(out.tree.x, w.x), minf(out.tree.y, w.y), maxf(out.tree.z, w.x), maxf(out.tree.w, w.y))
		for m in [P._water_mat] + ([pw._tiles.water_mat] if pw._tiles != null else []):
			var c = m.get_shader_parameter("shore_line")
			if not out.shore.has(c):
				out.shore.append(c)
		for m in [P._bld_mat, P._front_mat, P._town_mat, pw._sky_mat]:
			out.stray += int(_share(m).length() > 0.0 and _share(m).x >= 0.0)
		for m in [P._bld_mat, P._front_mat]:
			out.house = _span(out.house, float(m.get_shader_parameter("calm_house")))
		var piece: Array = _piece_share(S, t % S.buildings.size(), float(P._bld_mat.get_shader_parameter("calm_house")))
		out.asked += 1
		out.held += int(piece[1])
		out.piece = _span(out.piece, piece[0])
		out.fast.append(pw.town_run.y)
		out.low.append(_low_tones(P._cover_mat))
		if t > 0:
			out.pace = maxf(out.pace, absf(SimWrap.sdx(at, pw.view_cam_x)) * 360.0 / (tan(deg_to_rad(pw.cam_rig.fov) * 0.5) * pw.cam_rig.position.z))
		at = pw.view_cam_x
	out.sum = "%d" % S.tick
	for f in S.fighters:
		out.sum += "|%.9f,%.9f,%.6f" % [f.x, f.y, f.hp]
	return out


## The tones cover.gdshaderinc gives a dark, a middling and a pale plant or rock low on the ground, in relative luminance before the world's light: its calm_town, then its calm_pace. OWN: a ground's own middle tone,
## brighter than what it is drawn at, as in the desert.
func _low_tones(m: ShaderMaterial) -> Array:
	const OWN: float = 0.4
	var town = m.get_shader_parameter("calm_town")
	var by: Vector3 = Vector3.ZERO if town == null else town
	var out: Array = []
	for l in [0.09, 0.2, 0.3]:
		var d: float = maxf(l - by.z, 0.0)
		var c: float = lerpf(l, l - d + d / (1.0 + d / RenderLook.CALM_COVER), by.y)
		out.append(lerpf(c, lerpf(OWN, by.z, by.y), _share(m).x))
	return out


## How far each corner of a kind of tree goes toward a ground's tone, where the calm is `pace` on that ground (cover.gdshaderinc's vertex stage, its numbers from the tree's material): the foot of its wood, the top of its wood, and the most
## anything of it that isn't wood goes. h: the tree's height in units.
func _wood(kind: String, ground: String, h: float, pace: Vector2) -> Vector3:
	var pal: Image = (main.pane.planet._tree_mat.get_shader_parameter("biome_pal") as Texture2D).get_image()
	var mark: Color = pal.get_pixel(RenderBiomeLook.id_of(ground), RenderBiomeLook.ROW_STRATA)
	var part: float = (main.pane.planet._tree_mat.get_shader_parameter("calm_wood") as Vector2).x
	var a: Array = RenderCoverMeshes.mesh(kind, false).surface_get_arrays(0)
	var ys: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var foot := Vector2(9.0, 0.0)
	var top := Vector2(-9.0, 0.0)
	var rest: float = 0.0
	for k in range(ys.size()):
		var wood: bool = cs[k].a < 0.5 and cs[k].a > 0.1
		var up: float = lerpf(pace.x, pace.y, mark.b) * (1.0 - smoothstep(RenderLook.CALM_TALL.x, RenderLook.CALM_TALL.y, ys[k].y * h * RenderCoverMeshes.height_scale(kind)))
		var goes: float = up * part if wood else (up if cs[k].a > 0.5 else 0.0)
		if int(cs[k].r * 16.0) != RenderCoverMeshes.TRUNK:
			rest = maxf(rest, goes)
			continue
		if ys[k].y < foot.x:
			foot = Vector2(ys[k].y, goes)
		if ys[k].y > top.x:
			top = Vector2(ys[k].y, goes)
	return Vector3(foot.y, top.y, rest)


## The least and the most of a number seen so far, as x and y.
func _span(v: Vector2, a: float) -> Vector2:
	return Vector2(minf(v.x, a), maxf(v.y, a))


## What a piece that comes off house bi (VfxHub.wall_tones, which the falls and the hits throw) has of the colour its wall is built in: [the share, held at the floor?]. With wall_pieces on (data/vfx/collapse.json)
## it's told from the wall's front as the building shader lights it (face_k), and a piece is never darker than min_lum: one held there says nothing of the share, so it has the house's own (calm), if its wall is
## truly that dark, and -1 if not.
func _piece_share(S: SimState, bi: int, calm: float) -> Array:
	var b = S.buildings[bi]
	var wall: Color = RenderShapes.parts(b, RenderShapes.city_look(b, RenderShapes.look_of(RenderLanes.table(S), b)), -1.0)[0][RenderShapes.COL]
	var tone: Color = main.host.vfx.wall_tones(S, bi)[0]
	var face: float = 1.0
	if VfxCollapse.wall_pieces_on():
		face = VfxCollapse.p("wall_pieces", "face_k")
		var least: float = VfxCollapse.p("wall_pieces", "min_lum")
		if _lit(tone) <= least * 1.01:
			var k: float = face * calm
			return [calm if _lit(Color(wall.r * k, wall.g * k, wall.b * k)) <= least * 1.01 else -1.0, true]
	return [tone.get_luminance() / (wall.get_luminance() * face), false]


## A colour's brightness as the floor counts it (VfxHub._no_darker).
static func _lit(c: Color) -> float:
	var l: Color = c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b


func _even(v: Vector2, share: float) -> bool:
	return is_equal_approx(v.x, share) and is_equal_approx(v.y, share)


## The trees were sent `share` in every frame.
func _worn(p: Dictionary, share: Vector2) -> bool:
	return (p.tree as Vector4).is_equal_approx(Vector4(share.x, share.y, share.x, share.y))


func _whole(p: Dictionary, share: Vector2) -> bool:
	return (p.least as Vector2).is_equal_approx(share) and (p.most as Vector2).is_equal_approx(share)


func _run() -> void:
	await process_frame
	var duel: Dictionary = _play(900, false, true, true)
	_say(_whole(duel, RenderLook.RUN_CALM), "one on one, with a hard throw in it, the ground, its cover and the tile ground wear the same all the time (%s to %s)" % [duel.least, duel.most])
	_say(duel.shore == [RenderLook.RUN_CALM_SHORE], "the waterline is the soft one from the first frame to the last, on the strip and on the tile ground (%s)" % [duel.shore])
	_say(_worn(duel, RenderLook.RUN_CALM), "the trees are sent it all that time (%s)" % [duel.tree])
	if blink or bare:
		_end()
		return
	var pile: Dictionary = _play(1000, true, true, true)
	_say(_whole(pile, RenderLook.RUN_CALM_PILE) and pile.pace > 6.0, "so they do in a Pile-On, at its own share, with a run in it at up to %.1f pixels a tick (%s to %s)" % [pile.pace, pile.least, pile.most])
	var sands: Array = []
	var img: Image = (main.pane.planet._terrain_mat.get_shader_parameter("biome_pal") as Texture2D).get_image()
	for k in range(RenderBiomeLook.COUNT):
		if img.get_pixel(k, RenderBiomeLook.ROW_STRATA).b > 0.5:
			sands.append(RenderBiomeLook.name_of(k))
	_say(sands == ["desert", "savanna", "beach"] and RenderLook.RUN_CALM.y > RenderLook.RUN_CALM.x, "the palette the shaders read marks the desert, the savanna and the beach as sand, and no other ground (%s)" % [sands])
	_say(pile.shore == [RenderLook.RUN_CALM_SHORE] and _worn(pile, RenderLook.RUN_CALM_PILE), "in a Pile-On the waterline and the trees have it all the time too (%s, %s)" % [pile.shore, pile.tree])
	var near: Vector3 = _wood("acacia", "savanna", 160.0, RenderLook.RUN_CALM)
	var tall: Vector3 = _wood("acacia", "savanna", 700.0, RenderLook.RUN_CALM)
	var part: float = RenderLook.RUN_CALM.y * RenderLook.RUN_CALM_WOOD.x
	_say(absf(near.x - part) < 0.001 and absf(tall.x - part) < 0.001 and tall.y < 0.001 and near.z == 0.0 and tall.z == 0.0, "a savanna trunk goes %.2f of the way to its ground at the foot, the top of a tall tree's wood %.2f and its crown %.2f (a small tree's: %.2f at the top of its wood, %.2f)" % [tall.x, tall.y, tall.z, near.y, near.z])
	var others: Array = []
	for row in [["palm", "beach"], ["jungletree", "jungle"], ["jungletree", "savanna"], ["tree", "forest"], ["fir", "taiga"], ["mangrove", "wetland"]]:
		if _wood(row[0], row[1], 160.0, RenderLook.RUN_CALM) != Vector3.ZERO:
			others.append("%s on %s" % row)
	_say(others.is_empty(), "no palm and no tree of another kind goes any of it, on its own ground or at the savanna's edge (%s)" % [others])
	var cov: String = FileAccess.get_file_as_string("res://render/shaders/cover.gdshaderinc")
	_say(cov.count("bool wood = COLOR.a > 0.1 && COLOR.a < 0.5;") == 1 and cov.count("if (calm_pace.x > 0.0 && (COLOR.a > 0.5 || wood)) {") == 1 and cov.count("v_pace.x *= wood ? calm_wood.x : 1.0;") == 1 and cov.count("if (v_pace.x > 0.0 && !burnt) {") == 1, "the shader has those rules, and leaves burnt wood black")
	_say(_even(pile.house, RenderLook.RUN_CALM_HOUSE) and _even(duel.house, 1.0), "a house keeps the same share of its colour all through a Pile-On, and all of it one on one (%s, %s)" % [pile.house, duel.house])
	_say(_even(pile.piece, RenderLook.RUN_CALM_HOUSE) and _even(duel.piece, 1.0) and pile.held < pile.asked and duel.held < duel.asked, "a piece that comes off a house has the share its wall has (%s, %s; held at the darkest a piece may be: %d of %d, %d of %d)" % [pile.piece, duel.piece, pile.held, pile.asked, duel.held, duel.asked])
	var src: String = FileAccess.get_file_as_string("res://render/shaders/building.gdshader")
	_say(src.count("col = mix((col * wl_mul + wl_add) * calm_house, col, lit_w);") == 1 and src.count("calm_w = flat_shade(wallc, NORMAL, 0.35) * wl_mul + wl_add;") == 1, "the shader leaves a lit pane its own colour, in a run too")
	_say(duel.stray + pile.stray == 0, "the houses and the sky get none of the ground's (%d)" % (duel.stray + pile.stray))
	var quick: float = 0.0
	for t in range(SENT, duel.fast.size()):
		quick = maxf(quick, duel.fast[t])
	var there: int = SENT
	while there < duel.fast.size() - 1 and duel.fast[there] < quick - 0.001:
		there += 1
	var back: float = 0.0   # the most one of them comes back from its highest or its lowest, from the blow until all of the view's calm is there
	for k in range(3):
		var was: float = duel.low[SENT][k]
		var top: float = was
		var foot: float = was
		for t in range(SENT, there + 1):
			var l: float = duel.low[t][k]
			top = maxf(top, l)
			foot = minf(foot, l)
			back = maxf(back, maxf(top - l if top - was > 0.01 else 0.0, l - foot if was - foot > 0.01 else 0.0))
	_say(quick > 0.7 and back <= 0.01, "through the throw the plants and the rocks go one way: none comes back by more than %.3f in luminance (%.2f of the view's calm is there at tick %d)" % [back, quick, there])
	for row in [["with Reduce flashing off", true, false, true], ["with the switch off", false, true, true], ["without calm_town", true, true, false]]:
		var no: Dictionary = _play(500, true, row[1], row[2], row[3])
		_say(no.most == Vector2.ZERO and no.stray == 0 and no.tree.z + no.tree.w == 0.0 and no.shore == [RenderLook.WATER_FOAM] and _even(no.house, 1.0) and _even(no.piece, 1.0), "none %s (the ground %s, the houses %s, their pieces %s)" % [row[0], no.most, no.house, no.piece])
	var off: Dictionary = _play(1000, true, false, true)
	_say(off.sum == pile.sum, "the sim is the same with the switch on and off, after 1000 ticks")
	_end()


func _end() -> void:
	print("run calm check %s" % ("passed" if bad == 0 else "FAILED"))
	quit(0 if bad == 0 else 1)
