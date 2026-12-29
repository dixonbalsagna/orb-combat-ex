class_name RenderSeeThrough
extends RefCounted
## See-through (docs/rendering/pending/see-through; Orb's playtest of 19 Dec, items 3, 6 and 17): buildings in the way. Rendering's data
## (data/render/see-through.json). On, and always with walls on (S.wallsOn): the tile ground's band no longer brings a building down
## (bend.gdshaderinc globe_tower: every building stands, and within lensClear of the lens it isn't drawn); one between the lens and a
## fighter in view, as the ground draws it, is the see-through model (PlanetView.occluders_bent, PaneWorld; building.gdshader).

const PATH: String = "res://data/render/see-through.json"

static var near: bool = false   # the data's nearHouses: a building on ground the near rule holds down comes down with it (PlanetView.fore_houses)
static var calm: bool = false   # the data's calmTown, whether see-through acts or not: with Reduce flashing on, a view that moves fast calms what it passes (RenderLook.CALM_FAST)
static var run: bool = false   # the data's runCalm, which needs calmTown: with Reduce flashing on, the ground's light and dark are closer together, all the time (RenderLook.RUN_CALM)
static var on: bool = false   # the data's enabled; --seethrough, ?seethrough=1 on a local page; --noseethrough
static var own: bool = false   # the data's ownOpening: each player's hole opens only a building in front of them (RenderLook.OWN_NEAR)
static var trees: bool = false   # the data's treesWhole, whether see-through acts or not: a tree or a small plant the planet's turn brings to the near line goes whole, by its foot
static var slide: bool = false   # the data's slideBody, which needs ownOpening: a house opens for the finished enemy Camera's picture has gone over to as well (followed)
static var _data: Dictionary = {}


## The data, read once (an empty Dictionary when the file is missing or broken).
static func data() -> Dictionary:
	if _data.is_empty():
		var t: String = FileAccess.get_file_as_string(PATH)
		var d = JSON.parse_string(t) if t != "" else null
		_data = d if d is Dictionary else {}
	return _data


## Whether it acts in this match: the switch, or the walls (a wall a fighter touches must stand).
static func acts(S: SimState) -> bool:
	return on or ("wallsOn" in S and bool(S.get("wallsOn")))


## The slot of the finished enemy the slide camera's picture is over for (Camera's SplitRig._sld: from the tick it sets off until it's back), the last of them if there are two; -1 for nobody.
## One whose slot has been given to a new enemy meanwhile doesn't count (the match takes its mark F_AT back on the tick the body is down, so from the stop on it's asked whether the slot's body still lies there). Read only.
static func followed(rig, S: SimState) -> int:
	var k: int = -1
	for e in rig._sld:
		if float(e.go) <= 0.0 or float(e.back) >= 1.0 or e.no:
			continue
		var f = S.fighters[int(e.k)]
		var at: int = DirHorde._tg(f, DirFinish.F_AT)
		if at == int(e.at) or (at == 0 and int(e.end) >= 0 and DirHorde._gone(f)):
			k = int(e.k)
	return k


## Units: nearer the lens than this a building isn't drawn.
static func lens_clear() -> float:
	return float(data().get("lensClear", 300.0))
