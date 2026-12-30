extends "res://render/tools/house_foot_check.gd"
## With see-through on, both players are seen whatever house they are in or behind, and no house opens that isn't in front of one of them (Orb, 2026-12-24, rows 4 and 5: a house behind the fighter
## stood open; in a tower, a solid wall hid them with their arms out of it, and the opening was at the other player's end). The buildings solid to every body (wallsOn), as Orb plays it. Through the game's own main, every tick, in every pane:
##   - one player walks behind a house that stands in front of the fight's line while the other stands beside it, at --places houses;
##   - one player stands in a house on the line, close behind its front wall and then in its middle, as after a hit has put them there (on Orb's match a wall 35 units nearer than their chest was cut in
##     places only: tower 1587, ticks 10635 to 11420);
##   - the two stand a few houses apart on the line: the houses between them, in front of neither, stay whole (there seven were open, one of them in front of a player: tick 3010);
##   - the two are far apart, so the picture is split, and each walks behind a house of their own;
##   - each of the houses walked behind is then brought down with the player behind it: its falling tiers (RenderCollapse) hide them no more than it did;
##   - the fight's line is turned (SimSwing), so that houses far off it at the start stand on it or in front of it: the walk behind and the stand inside again, at those (QA staged both on a line that
##     had never turned and the old opening showed the body every time; on Orb's match the line had turned);
##   - one player throws the other down a street at tier 4, through what stands there, and stands up in it;
## Asked of every tick: each player's middle, head, feet and sides: no solid wall between any of them and the lens (HouseSeen: part by part, by the building shader's own rule);
## and a house wholly behind both players is whole, as is any other that hides nobody and hasn't for LATE ticks.
## Each LIST ticks the houses the rule looks at (PlanetView.in_way) are held against a walk over every house of the planet: none that stands in the way of a player is left out.
## And at every one of those looks the ground kept for each house in front of the line (PlanetView._base_y) is World's own to the bit: craters, falling houses and the turns are in the scenes.
##   godot --headless --path . --script res://render/tools/house_seen_check.gd [-- --places=5 --planet=7 --one --as-before | --bases-stuck]
## --as-before: the front row's one long patch, the first two fighters' holes and a house kept whole for everyone when a body is thrown at it: it must fail.
## --bases-stuck: a house's ground, once kept, is never read again: the last row must fail.

const HouseSeen = preload("res://render/tools/house_seen.gd")
const LATE: int = 90
## Where the scenes may play, [planet, landing]: the first with houses enough in front of the line (--planet's own landings come before these). Towns move with the planets' data, so one fixed start may have none.
const STARTS: Array = [[7, 3], [7, 0], [7, 1], [7, 2], [4, 3], [4, 0], [5, 3], [5, 0], [9, 3], [9, 0]]
const LIST: int = 20
const SPLIT_AT: float = 1600.0   # two players this far apart along the line have a picture each (from 1,200 on)
const OFF_LINE: float = 1000.0   # a house this far off the line at the start is on it only because it turned
const TURN_REACH: float = 6000.0   # ... and this near the fight along it, to be walked to
const JUMP: float = 60.0   # a player drawn this much further from where they were a tick ago than their speed takes them was put there by this check, or by the walls it held them against. A house opens for them in OWN_IN_S
const ARMS: float = 0.45 * FighterView.HEIGHT   # a wall between the lens and this far from a player's middle to either side is in their way: the arms they fight with. So is one it passes within OWN_NEAR of, the rule's own margin

var s_tick: int = -1
var s_about: int = -1        # the house a scene is about, till it's struck
var s_scene := {}            # scene -> looks with that house in this check's list, gone from the picture with its hill, too near the lens to be drawn, and missing for no reason the picture has
var s_from: int = 0          # when this scene began: what stood open in the last one is closing
var s_looks: int = 0
var s_way: int = 0
var s_way2: int = 0          # ... in the second half of a split: it draws the first one's houses and keeps no list of its own, and this check once saw none there
var s_hid: int = 0
var s_hid_at := {}           # what -> [ticks a player had a hidden part, the first]
var s_behind: int = 0
var s_beside: int = 0
var s_open_at := {}
var s_free: int = 0
var s_last := {}             # pane and building -> the last tick it was in the way
var s_how: Array = [0, 0, 0, 0]
var s_stood: int = 0         # houses that should have come down and didn't
var s_turns: int = 0         # turns of the line taken and finished
var s_far: int = 0           # houses tried that the turn brought to the line
var s_bases: int = 0         # kept grounds looked at, and those that weren't World's
var s_stale: int = 0
var s_list: int = 0          # houses in a player's way found by the walk over all of them, and those the rule's own list had left out
var s_left: int = 0
var s_dug: int = 0           # craters that moved the ground of a house in front of the line
var s_tiers: int = 0         # looks at a player with a falling tier in the way
var s_at := {}               # pane and player -> [where they were drawn last, the tick this check last put them somewhere else]
var s_put: int = 0           # looks within a house's opening time of that, with a wall in the way: not asked


func _look(_what: String) -> void:
	pass


func _count(what: String) -> void:
	var S: SimState = main.host.S
	var tk: int = main.host.ticks
	if tk == s_tick:
		return
	s_tick = tk
	for pw in _panes():
		var q: int = main.panes.find(pw)
		var frames: Dictionary = HouseSeen.near(S, pw)
		if s_about >= 0:
			if OS.get_cmdline_user_args().has("--lose-house"):
				frames.erase(s_about)   # (the control)
			var why: int = 0 if frames.has(s_about) else 3
			if why == 3 and float((pw.planet.fore_down.get(s_about, Vector2.ZERO) as Vector2).x) < 0.0:
				why = clampi(int(pw.planet._fore_was.get(s_about, 1)), 1, 2)
			var n4: Array = s_scene.get(what, [0, 0, 0, 0])
			n4[why] += 1
			s_scene[what] = n4
		for bi in pw.planet._fore_was:
			s_bases += 1
			s_stale += int(pw.planet._base_y(S, S.buildings[bi], bi) != WorldStructures.baseY(S, S.buildings[bi]))
		var seen: Array = []
		for i in range(2):
			var c: Vector3 = pw.fighter_views[i].position + Vector3(0.0, 0.5 * FighterView.HEIGHT, 0.0)
			if pw.cam_rig.is_position_behind(c):
				continue
			var inside: bool = Rect2(0.0, 0.0, 1280.0, 720.0).has_point(pw.cam_rig.unproject_position(c))   # (one just outside this half's picture still has their house open, for when they come in; whether they're seen isn't asked)
			if inside:
				seen.append(c)
				s_looks += 1
			var key := Vector2i(q, i)
			var at := Vector2(pw.view_cam_x + c.x, c.y)
			var had: Array = s_at.get(key, [at, tk])
			var step: float = Vector2(SimWrap.sdx(had[0].x, at.x), at.y - had[0].y).length()
			var put: int = tk if step - Vector2(S.fighters[i].vx, S.fighters[i].vy).length() * SimConst.DT > JUMP else int(had[1])
			s_at[key] = [at, put]
			var worst: Array = [0, -1]
			var tier: bool = false
			for p in (HouseSeen.body(c) if inside else []):
				for bi in frames:
					for w in HouseSeen.walls(frames[bi], pw.cam_rig.position, p):
						tier = tier or bi is Vector2i
						var d: int = HouseSeen.drawn(S, pw, bi, w)
						if d > int(worst[0]):
							worst = [d, bi]
			var go: Vector3 = (Vector3(S.fighters[i].vx, S.fighters[i].vy, 0.0) * RenderLook.OWN_AHEAD_S).limit_length(RenderLook.OWN_AHEAD_MOST)   # (it opens before he's there)
			var round_him: Array = HouseSeen.body(c) + [c + Vector3(ARMS, 0.0, 0.0), c - Vector3(ARMS, 0.0, 0.0), c + Vector3(0.0, -ARMS, 0.0), c + go + go.normalized() * ARMS]
			for bi in frames:
				if bi is Vector2i and pw.planet.covers(S, pw._tiles, pw.cam_rig.position, pw.view_cam_x, HouseSeen.house(bi), round_him, RenderLook.OWN_NEAR):
					s_last[Vector2i(q, HouseSeen.house(bi))] = tk   # a falling house's tiers open together: he is behind the space they span
			var v := Vector2(S.fighters[i].vx, S.fighters[i].vy)
			if v.length() >= RenderLook.GHOST_AHEAD_V:   # thrown: what he'll be behind at any tick of the next GHOST_AHEAD_S, seen from a lens that keeps up with him, may be open already
				var r: float = pw._tiles._reff if pw._tiles._reff > 0.0 else pw._tiles.field.R
				for t in range(1, int(RenderLook.GHOST_AHEAD_S / SimConst.DT) + 1):
					var far := func(p: Vector3) -> Vector3:
						var a: float = v.x * SimConst.DT * t / r
						var h: float = p.y + v.y * SimConst.DT * t + r
						return Vector3(p.x * cos(a) + h * sin(a), h * cos(a) - p.x * sin(a) - r, p.z)
					for p in HouseSeen.body(c):
						for bi in frames:
							if not HouseSeen.walls(frames[bi], far.call(pw.cam_rig.position), far.call(p), RenderLook.OWN_NEAR).is_empty():
								s_last[Vector2i(q, HouseSeen.house(bi))] = tk
			for p in round_him:
				for bi in frames:
					if not HouseSeen.walls(frames[bi], pw.cam_rig.position, p, RenderLook.OWN_NEAR).is_empty():
						s_last[Vector2i(q, HouseSeen.house(bi))] = tk
			s_tiers += int(tier)
			s_how[int(worst[0])] += int(inside)
			s_way += 1 if int(worst[0]) > 0 else 0
			s_way2 += 1 if int(worst[0]) > 0 and q > 0 else 0
			if int(worst[0]) == HouseSeen.HIDDEN and tk - put <= int(ceil(RenderLook.OWN_IN_S / SimConst.DT)):
				s_put += 1
			elif int(worst[0]) == HouseSeen.HIDDEN:
				s_hid += 1
				var e: Array = s_hid_at.get(what, [0, "tick %d, player %d by %s in pane %d" % [tk, i + 1, "building %d" % worst[1] if worst[1] is int else "a falling tier of building %d" % worst[1].x, q]])
				e[0] += 1
				s_hid_at[what] = e
		if seen.is_empty():
			continue
		if tk % LIST == 0:
			var pts: Array = []
			for i in range(2):
				pts.append_array(pw._body_points(S, i, pw.fighter_views[i].position + Vector3(0.0, 0.5 * FighterView.HEIGHT, 0.0)))
			var few: Array = pw.planet.in_way(S, pw._tiles, pw.cam_rig.position, pw.view_cam_x, pts)
			for bi in range(S.buildings.size()):
				if pw.planet.covers(S, pw._tiles, pw.cam_rig.position, pw.view_cam_x, bi, pts, RenderLook.OWN_KEEP):
					s_list += 1
					s_left += int(not few.has(bi))
		for bi in frames:
			var z: Vector2 = HouseSeen.depths(frames[bi])
			var behind: bool = seen.all(func(c) -> bool: return z.y < c.z)
			if not behind and not (tk - int(s_last.get(Vector2i(q, HouseSeen.house(bi)), -1000)) > LATE and tk - s_from > LATE):
				continue
			s_free += 1
			if HouseSeen.opened(S, pw, bi, frames[bi]):
				s_behind += 1 if behind else 0
				s_beside += 0 if behind else 1
				var e: Array = s_open_at.get(what, [0, "tick %d, building %s in pane %d, %s" % [tk, bi, q, "behind both" if behind else "in nobody's way"]])
				e[0] += 1
				s_open_at[what] = e


## Both held where they are: the first at x on the line, the second at x2. go: how fast the first is moving along it, as the match has it (the opening looks ahead of a moving body).
func _hold(x: float, x2: float, go: float = 0.0) -> void:
	var S: SimState = main.host.S
	for i in range(2):
		var f = S.fighters[i]
		f.ai = null
		f.hp = 100000.0
		f.x = SimWrap.wrap(x if i == 0 else x2)
		f.z = 0.0
		f.y = WorldTerrain.groundY(S, f.x, f.z)
		f.vx = go if i == 0 else 0.0
		f.vy = 0.0


## Where the front wall of a house is at dx beside its middle, in the line as it lies now (its footprint turns with the line; b.g is its place on the plan, which doesn't).
func _front(b, dx: float) -> float:
	var hd: float = 0.5 * PlanetView._depth(b).y
	var det: float = float(b.fax) * float(b.fbz) - float(b.fbx) * float(b.faz)
	var out: float = float(b.z)
	for k in range(1, 1200):
		var t: float = float(k)
		if absf((float(b.fbz) * dx - float(b.fbx) * t) / det) > 0.5 * float(b.w) or absf((float(b.fax) * t - float(b.faz) * dx) / det) > hd:
			break
		out = float(b.z) + t
	return out


## The first stands in house b, his chest `deep` units behind its front wall, the second beside it.
func _inside(what: String, b, deep: float) -> void:
	var S: SimState = main.host.S
	s_from = main.host.ticks
	for k in range(100):
		var dx: float = -0.2 * float(b.w) if SimBox.square(b) else 0.0
		_hold(float(b.x) + dx, float(b.x) + SimBox.halfX(b) + 170.0)
		S.fighters[0].z = _front(b, dx) - deep
		_frame(SimIntent.new())
		if k >= 45:
			_count(what)


## The two stand at x and x2 with houses between them.
func _apart(what: String, x: float, x2: float) -> void:
	s_from = main.host.ticks
	for k in range(LATE + 90):
		_hold(x, x2)
		_frame(SimIntent.new())
		if k >= 45:
			_count(what)


## The two far apart, each walking behind a house from one side of it to the other, the first to the right and the second to the left: the picture is split.
func _split(what: String, b, b2) -> void:
	var gap: float = maxf(SimBox.halfX(b), SimBox.halfX(b2)) + 200.0
	var steps: int = int(2.0 * gap / 7.0)
	s_from = main.host.ticks
	for k in range(120 + steps):
		var dx: float = -gap + 7.0 * maxf(float(k) - 120.0, 0.0)
		_hold(float(b.x) + dx, float(b2.x) - dx, 420.0 if k >= 120 else 0.0)
		main.host.S.fighters[1].vx = -420.0 if k >= 120 else 0.0
		_frame(SimIntent.new())
		if k >= 90:
			_count(what)


## The first walks along the line behind house b, from one side of it to the other and back to its middle, the second standing beside it; then it's brought down, in front of the first.
func _behind(what: String, b, from: float) -> void:
	var S: SimState = main.host.S
	var gap: float = SimBox.halfX(b) + 260.0
	var x: float = float(b.x) - gap * from
	var by: float = float(b.x) + (SimBox.halfX(b) + 160.0) * from
	var steps: int = int(2.0 * gap / 7.0)
	var back: int = int(gap / 7.0)
	s_from = main.host.ticks
	s_about = b.idx
	for k in range(60 + steps + back):
		_hold(x, by, 0.0 if k < 60 else 420.0 * from * (1.0 if k < 60 + steps else -1.0))
		if k >= 60:
			x += 7.0 * from * (1.0 if k < 60 + steps else -1.0)
		_frame(SimIntent.new())
		if k >= 45:
			_count(what)
	s_about = -1
	WorldStructures.damageBuilding(S, b, 1.0e9, S.fighters[1], "implode", float(b.x) - 500.0)
	if b.alive:
		s_stood += 1
	for k in range(200):
		_hold(x, by)
		_frame(SimIntent.new())
		_count(what + ", brought down")


## The line turned onto house h, which stands well off it: the two stand where h is at 45 degrees from the line and it's turned that far about the first of them. Gives every house that was OFF_LINE or more
## from the line and is now on it or in front of it, near them; none if it was turned the other way (way: 1 or -1).
func _turned(h, way: float) -> Array:
	var S: SimState = main.host.S
	var was := {}
	for b in S.buildings:
		was[int(b.idx)] = float(b.z)
	var x: float = float(h.x) - absf(float(h.z))
	var taken: bool = false
	var ran: int = 0
	for k in range(900):
		_hold(x, x + 400.0)
		if k >= 30 and not taken:
			taken = SimSwing.ask(S, {"deg": 45.0 * way, "cause": "small", "pivotX": S.fighters[0].x})
		_frame(SimIntent.new())
		ran += int(S.swing.active)
		if taken and ran > 0 and not S.swing.active:
			break
	for k in range(60):   # (the far houses' places are brought up to date a share a tick once it rests)
		_hold(S.fighters[0].x, float(S.fighters[0].x) + 400.0)
		_frame(SimIntent.new())
	var out: Array = S.buildings.filter(func(b) -> bool: return b.alive and absf(float(was[int(b.idx)])) > OFF_LINE and float(b.z) + SimBox.halfZ(b) > 60.0 and float(b.z) < 700.0 and absf(SimWrap.sdx(S.fighters[0].x, float(b.x))) < TURN_REACH)
	print("the line turned by %.0f degrees about x %.0f: %s, %d ticks turning; building %d went from %.0f off it to %.0f, %d houses that were %.0f or more off it are on it or in front" % [45.0 * way, x, "taken" if taken else "REFUSED", ran, h.idx, was[int(h.idx)], h.z, out.size(), OFF_LINE])
	return out


## A crater is dug at the foot of house b, in front of the line, with the two standing on either side of it: its ground isn't what it was.
func _foot_dug(what: String, b) -> void:
	var S: SimState = main.host.S
	var side: float = SimBox.halfX(b) + 260.0
	s_from = main.host.ticks
	for k in range(120):
		_hold(float(b.x) - side, float(b.x) + side)
		if k == 60:
			var was: float = WorldStructures.baseY(S, b)
			var i: int = int(b.idx) * 3
			WorldStore.add(S, S.bDir[i], S.bDir[i + 1], S.bDir[i + 2], 260.0, 60.0, 0.0, 1.0, 0, 0, S.T, 0, -1)
			print("a crater at the foot of building %d: its ground went from %.2f to %.2f" % [b.idx, was, WorldStructures.baseY(S, b)])
			s_dug += int(absf(WorldStructures.baseY(S, b) - was) > 1.0)
		_frame(SimIntent.new())
		if k >= 45:
			_count(what)


## A match at the start the scenes play at (house_foot_check's, whose landing is always 3).
var at_start: Array = [7, 3]
func _begin(seed: int) -> void:
	main.start_match(seed, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": int(at_start[0]), "touch": int(at_start[1]), "planetGen": 3, "planetSize": "medium"})
	while main.host.loading():
		main.frame(1.0 / 60.0)
	c_was.clear()
	c_turn.clear()
	c_hp.clear()
	c_gone_last.clear()
	c_last = -1


## The houses in front of the line, the tallest first.
func _in_front(S: SimState) -> Array:
	var on: Array = []
	for b in S.buildings:
		if b.alive and float(b.g.z) - 0.5 * PlanetView._depth(b).y > 40.0 and float(b.g.z) < 700.0:
			on.append(b)
	on.sort_custom(func(p, q) -> bool: return p.h > q.h)
	return on


## Enough of them for the scenes: as many as are asked for, and for a split one far enough along the line from the tallest or the lowest.
func _enough(on: Array) -> bool:
	if on.is_empty() or on.size() < int(opt.places):
		return false
	return has.has("one") or on.any(func(b) -> bool: return maxf(absf(SimWrap.sdx(float(on[0].x), float(b.x))), absf(SimWrap.sdx(float(on[-1].x), float(b.x)))) > SPLIT_AT)


func _run() -> void:
	await process_frame
	main.started = true
	RenderTileField.steady_fill = true
	if not has.has("one"):
		main.split_view = SplitView.new()
		main.add_child(main.split_view)
		main.split_view.attach(main)
	RenderSeeThrough.on = true
	RenderSeeThrough.near = true
	RenderSeeThrough.own = not has.has("as-before")
	PlanetView.base_stuck = has.has("bases-stuck")
	RenderCollapse.on = true
	PlanetView.record_writes = true
	var starts: Array = STARTS.filter(func(p) -> bool: return p[0] == int(opt.planet)) + STARTS.filter(func(p) -> bool: return p[0] != int(opt.planet))
	var S: SimState = null
	var on: Array = []
	for p in starts:
		at_start = p
		_begin(int(opt.seed))
		S = main.host.S
		on = _in_front(S)
		var all: Array = S.buildings.filter(func(b) -> bool: return b.alive)
		print("     planet %d, landing %d: %d houses in front of the line, of %d (%d of them within 700 behind it, %d further in front)" % [p[0], p[1], on.size(), S.buildings.size(), all.filter(func(b) -> bool: return float(b.g.z) <= 0.0 and float(b.g.z) > -700.0).size(), all.filter(func(b) -> bool: return float(b.g.z) >= 700.0).size()])
		if _enough(on):
			break
	if not _enough(on):
		_say(false, "0. no start of the %d has %s houses in front of the line: nothing was looked at" % [starts.size(), opt.places])
		print("house seen check FAILED")
		quit(1)
		return
	print("the scenes play on planet %d, landing %d, with %d houses in front of the line" % [at_start[0], at_start[1], on.size()])
	S.wallsOn = true
	var n: int = mini(int(opt.places), on.size())
	for k in range(n):   # the tallest, the lowest and some between
		var b = on[int(round(float(k) * float(on.size() - 1) / maxf(float(n - 1), 1.0)))]
		_behind("behind building %d (%s, %.0f wide, %.0f high)" % [b.idx, b.kind, b.w, b.h], b, 1.0 if k % 2 == 0 else -1.0)
	if not has.has("one"):
		_begin(int(opt.seed))
		S = main.host.S
		S.wallsOn = true
		for k in range(2):
			var b = on[int(round(float(k) * float(on.size() - 1)))]
			var b2 = null
			for c in on:   # the nearest that is far enough off for two pictures
				var d: float = absf(SimWrap.sdx(float(S.buildings[b.idx].x), float(S.buildings[c.idx].x)))
				if d > SPLIT_AT and (b2 == null or d < absf(SimWrap.sdx(float(S.buildings[b.idx].x), float(b2.x)))):
					b2 = S.buildings[c.idx]
			if b2 != null:
				_split("split, behind buildings %d and %d" % [b.idx, b2.idx], S.buildings[b.idx], b2)
	_begin(int(opt.seed))
	S = main.host.S
	S.wallsOn = false   # (held there every tick: with walls the match puts them out of it)
	var in_it: Array = S.buildings.filter(func(b) -> bool: return b.alive and b.w > 120.0 and absf(float(b.g.z)) < 0.5 * PlanetView._depth(b).y - 40.0)
	in_it.sort_custom(func(p, q) -> bool: return p.h > q.h)
	for k in range(mini(3, in_it.size())):
		var b = in_it[int(round(float(k) * float(in_it.size() - 1) / 2.0))]
		for deep in [35.0, 60.0, 0.5 * PlanetView._depth(b).y]:
			_inside("in building %d (%s, %.0f high), %.0f behind its front wall" % [b.idx, b.kind, b.h, deep], b, deep)
	S.wallsOn = true
	var row: Array = S.buildings.filter(func(b) -> bool: return b.alive and float(b.g.z) + 0.5 * PlanetView._depth(b).y > 60.0 and float(b.g.z) < 700.0)
	row.sort_custom(func(p, q) -> bool: return p.x < q.x)
	var pairs: int = 0
	for k in range(1, row.size() - 1):   # a house with room on either side of it: they stand past its ends
		var b = row[k]
		var x: float = float(b.x) - 0.5 * float(b.w) - 260.0
		var x2: float = float(b.x) + 0.5 * float(b.w) + 260.0
		if pairs < 3 and k % maxi(1, row.size() / 4) == 1:
			pairs += 1
			_apart("either side of building %d" % b.idx, x, x2)
	for b in [row[0], row[row.size() / 2]]:
		_foot_dug("a crater at the foot of building %d" % b.idx, b)
	var way: float = 1.0
	for side in [-1.0, 1.0]:   # a house behind the line and one in front of it, both far off
		_begin(int(opt.seed))
		S = main.host.S
		S.wallsOn = true
		var off: Array = S.buildings.filter(func(b) -> bool: return b.alive and b.w > 120.0 and float(b.z) * side > 1200.0 and float(b.z) * side < 6000.0)
		if off.is_empty():
			print("no house stands 1,200 to 6,000 units %s the line" % ("behind" if side < 0.0 else "in front of"))
			continue
		off.sort_custom(func(p, q) -> bool: return absf(p.z) < absf(q.z))
		var h: int = int(off[off.size() / 2].idx)
		var far: Array = _turned(S.buildings[h], way * side)
		if absf(float(S.buildings[h].z)) > 700.0:   # the other way round, then
			way = -way
			_begin(int(opt.seed))
			S = main.host.S
			S.wallsOn = true
			far = _turned(S.buildings[h], way * side)
		s_turns += int(absf(float(S.buildings[h].z)) < 700.0)
		var deg: float = 45.0 * way * side
		var front: Array = far.filter(func(b) -> bool: return float(b.z) - SimBox.halfZ(b) > 40.0)
		var over: Array = far.filter(func(b) -> bool: return b.w > 120.0 and absf(float(b.z)) < 0.5 * minf(float(b.w), PlanetView._depth(b).y) - 40.0)
		for l in [front, over]:
			l.sort_custom(func(p, q) -> bool: return p.h > q.h)
		S.wallsOn = false
		for b in over.slice(0, 2):
			s_far += 1
			for deep in [35.0, 0.5 * PlanetView._depth(b).y]:
				_inside("line turned %.0f, in building %d (%s, %.0f high), %.0f behind its front wall" % [deg, b.idx, b.kind, b.h, deep], b, deep)
		S.wallsOn = true
		for b in front.slice(0, 2):
			s_far += 1
			_behind("line turned %.0f, behind building %d (%s, %.0f high)" % [deg, b.idx, b.kind, b.h], b, 1.0)
	_begin(int(opt.seed))
	main.host.S.wallsOn = true
	s_from = 0
	_throw(float(opt.x))
	for w in s_hid_at:
		print("     hidden %d times: %s, first at %s" % [s_hid_at[w][0], w, s_hid_at[w][1]])
	for w in s_open_at:
		print("     open %d times: %s, first at %s" % [s_open_at[w][0], w, s_open_at[w][1]])
	var ok: bool = _say(n > 0 and s_way > 200 and (s_way2 > 100 or has.has("one")) and s_tiers > 20 and s_stood == 0 and s_hid == 0, "%d looks at a player, %d with a wall in the way (%d in the split's second half, %d a falling tier's): cut away %d, see-through %d, hidden in some part %d (and %d while a house opened for one this check had just put behind it)" % [s_looks, s_way, s_way2, s_tiers, s_how[1], s_how[2], s_hid, s_put])
	var all4: Array = [0, 0, 0, 0]
	for w in s_scene:
		for e in range(4):
			all4[e] += int(s_scene[w][e])
		if int(s_scene[w][0]) < int(s_scene[w][1]) + int(s_scene[w][2]) + int(s_scene[w][3]):
			print("     told, not judged: %s: the house is in the picture on only %d looks, gone with its hill on %d, too near the lens on %d, missing on %d" % ([w] + s_scene[w]))
	ok = _say(int(all4[0]) > 200 and int(all4[3]) == 0, "%d looks with a scene's own house standing: %d in the list, %d gone from the picture with its hill, %d too near the lens, %d missing without a reason" % [all4[0] + all4[1] + all4[2] + all4[3], all4[0], all4[1], all4[2], all4[3]]) and ok
	ok = _say(s_free > 200 and s_behind + s_beside == 0, "%d looks at a house in nobody's way: %d behind both players open, %d others open" % [s_free, s_behind, s_beside]) and ok
	ok = _say(s_turns == 2 and s_far >= 2, "the line turned %d times of 2, and %d houses it brought to the fight were tried" % [s_turns, s_far]) and ok
	ok = _say(s_bases > 1000 and s_dug > 0 and s_stale == 0, "%d looks at a house's kept ground, %d craters moved one, %d not World's own" % [s_bases, s_dug, s_stale]) and ok
	ok = _say(s_list > 100 and s_left == 0, "%d times a house in a player's way was found by a walk over every house: the rule's own list had left out %d" % [s_list, s_left]) and ok
	print("house seen check %s" % ("passed" if ok else "FAILED"))
	quit(0 if ok else 1)


func _say(ok: bool, what: String) -> bool:
	print("%s %s" % ["ok  " if ok else "FAIL", what])
	return ok
