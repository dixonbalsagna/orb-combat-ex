class_name VfxBlowMarks
extends RefCounted
## What says a blow landed while Reduce flashing is on (RL-529; docs/vfx/calm-beam.md). Nothing here has a colour of its own: it is drawn a small step darker than whatever is behind it (blow_dust.gdshader),
## so it is read by where it is, its size and its shape, and is never a change that counts as a flash. One soft puff at the FAR side of the struck body along the blow, never at the fist and never between the
## two; `blow_marks.step` adds, in order: 2, little pieces that lie on the ground under the struck body; 3, a few slow flying ones for a heavy or a launch.
## One puff per place per share_s: it rises and goes once, and later blows there in that time add none (a puff kept alive by every blow was a stain in the ground through a long flurry). Presentation only: it reads the events and the fighters, draws no sim random number and writes nothing.
## Drawn by shard_view.gd (shapes 14, the piece, and 15, the puff).

const CHIP_SHAPE: float = 14.0
const PUFF_SHAPE: float = 15.0
const CAP: int = 96                 # chips alive at once; the oldest goes first
const WEIGHTS: Dictionary = {"light": 0, "medium": 1, "heavy": 2}
const LAUNCH: int = 3


## One chip or puff.
class Mark:
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0
	var vx: float = 0.0
	var vy: float = 0.0
	var r: float = 8.0             # half a chip's length, or a puff's radius
	var rot: float = 0.0
	var spin: float = 0.0
	var age: float = 0.0           # seconds
	var seed: float = 0.0
	var flat: float = 1.0          # a puff's height over its width (a scuff lies flat)
	var born: float = 0.0          # a puff: the sim time it was made
	var key: int = 0               # a puff: 0 the body's, 1 the heels', 2 the scuff
	var floor: float = NAN         # a flying chip: the ground's height as it last asked


var chips: Array = []          # pieces, lying or flying (steps 2 and 3)
var jolts: Dictionary = {}     # struck fighter -> {age, dir, w}: the body as drawn knocked back and easing home (every blow; drawing only)
var puffs: Array = []
var bursts: Array = []         # the stars at the points of contact: {x, y, z, age (ticks), points, col, w; f, by: the struck fighter and the striker's slot; dir; placed: moved to the striking limb as drawn}
var made: Dictionary = {}          # for the checks: what was made, by kind
var _ground: Callable = Callable()
var _k: int = 0


static func body_on() -> bool:
	return bool(p("body")["on"])


## One body striking another (the sim's body_hit: the contact, and the closing speed): a blow's puff and chips centred on the
## contact, behind both bodies. A slow brush draws nothing; a pair reporting again within again_ticks draws once.
func _body(S: SimState, e) -> void:
	var at: int = int(VfxHub._g(e, "actor", -1))
	var to: int = int(VfxHub._g(e, "target", -1))
	if at < 0 or to < 0 or at >= S.fighters.size() or to >= S.fighters.size():
		return
	var d: Dictionary = p("body")
	var bh: float = float(e.amount) / VfxLook.BH
	var speed: Array = d["speed"]
	if bh < float(speed[0]):
		return
	var w: int = 2 if bh >= float(speed[2]) else (1 if bh >= float(speed[1]) else 0)
	var pair: int = mini(at, to) * 64 + maxi(at, to)
	if _bodies.has(pair) and S.tick - int(_bodies[pair]) < int(d["again_ticks"]):
		return
	_bodies[pair] = S.tick
	var A = S.fighters[at]
	var T = S.fighters[to]
	var far: float = 1.0 if SimWrap.sdx(A.x, T.x) >= 0.0 else -1.0
	var x: float = SimWrap.wrap(float(e.x) - far * (float(p("side_u")) + float(p("puff_r")[w]) * 0.8))      # _blow sets its puff that far on
	_blow(S, x, float(e.y) - float(p("mid_u")), minf(float(e.z), minf(A.z, T.z)), Vector2(far, 0.18).normalized(), w)


var _bodies: Dictionary = {}      # pair -> the tick it last drew


static func p(key: String):
	return VfxBeamLook._group("blow_marks")[key]


func reset() -> void:
	chips.clear()
	puffs.clear()
	jolts.clear()
	bursts.clear()
	made.clear()
	_bodies.clear()
	_k = 0


func _hash() -> float:
	_k += 1
	return fposmod(sin(float(_k) * 12.9898) * 43758.5453, 1.0)


## The blows of one tick. ground: f(x, z) -> the ground's height there.
func on_events(S: SimState, events: Array, ground: Callable) -> void:
	_ground = ground
	for e in events:
		if e.type == "body_hit" and body_on():
			_body(S, e)
		if e.type == "damage":
			_knock(S, e)
		if e.type == "damage" and WEIGHTS.has(String(e.kind)) and bool(VfxHub._g(e, "number", true)) and float(VfxHub._g(e, "attacker", -1.0)) >= 0.0:      # a blow, not a landing or a wall
			var v: int = int(VfxHub._g(e, "victim", -1))
			var a: int = int(VfxHub._g(e, "attacker", -1))
			var x: float = float(e.x)
			var y: float = float(e.y) - 90.0
			var z: float = float(VfxHub._g(e, "z", 0.0))
			var dir: float = 0.0
			if v >= 0 and v < S.fighters.size():
				x = S.fighters[v].x
				y = S.fighters[v].y
				z = S.fighters[v].z
			if a >= 0 and a < S.fighters.size():
				dir = signf(SimWrap.sdx(S.fighters[a].x, x))
			if dir == 0.0:
				dir = 1.0
			_blow(S, x, y, z, Vector2(dir, 0.18).normalized(), int(WEIGHTS[String(e.kind)]))
		elif e.type == "launch":
			var s: int = int(e.actor)
			if s >= 0 and s < S.fighters.size():
				var f = S.fighters[s]
				var go := Vector2(f.vx, f.vy)
				_blow(S, f.x, f.y, f.z, go.normalized() if go.length() > 1.0 else Vector2(1.0, 0.3).normalized(), LAUNCH)


## Every blow knocks the struck body as drawn, a blocked one too (its event's kind is "guard"; its weight says how hard) and a point-blank shot in a brawl.
## Not a landing, a wall, a beam or a tick of a struggle (no attacker, or no damage number).
func _knock(S: SimState, e) -> void:
	var v: int = int(VfxHub._g(e, "victim", -1))
	var a: int = int(VfxHub._g(e, "attacker", -1))
	if v < 0 or v >= S.fighters.size() or a < 0 or a >= S.fighters.size() or not bool(VfxHub._g(e, "number", true)):
		return
	var kind: String = String(e.kind)
	var w: int = int(WEIGHTS.get(kind, -1))
	if kind == "guard":
		w = int(WEIGHTS.get(String(VfxHub._g(e, "weight", "")), 0))
	elif kind == "blast":
		w = int(WEIGHTS.get(String(VfxHub._g(e, "mode", "")).trim_prefix("brawl_"), -1))
	if w < 0:
		return
	var dir: float = signf(SimWrap.sdx(S.fighters[a].x, S.fighters[v].x))
	if dir == 0.0:
		dir = 1.0
	jolts[S.fighters[v]] = {"age": 0.0, "dir": dir, "w": w, "by": String(S.fighters[a].id).to_upper()}
	_burst(S.fighters[v], String(S.fighters[a].id).to_upper(), dir, w, a)


## The star at the point of contact: every blow that there is room for. At most one on a spot in star_gap ticks (four a second, six clear ticks between two) and star_max up at once;
## a blow in between shows the knock alone.
## It is born at the struck body's near side, and moved once, at its first drawing, to the striking limb as drawn (`place`); the rule of one on a spot goes by where it was born (`sx`, `sy`), the same for every blow on a body.
func _burst(f, who: String, dir: float, w: int, by: int = -1) -> void:
	var x: float = SimWrap.wrap(f.x - dir * float(p("star_side")))
	var y: float = f.y + float(p("star_mid"))
	var up: int = 0
	for b in bursts:
		if int(b.age) < int(p("star_ticks")):
			up += 1
		if Vector2(SimWrap.sdx(b.sx, x), y - float(b.sy)).length() < float(p("share_u")) or Vector2(SimWrap.sdx(b.x, x), y - float(b.y)).length() < float(p("share_u")):
			made["burst_held"] = int(made.get("burst_held", 0)) + 1
			return
	if up >= int(p("star_max")):
		made["burst_held"] = int(made.get("burst_held", 0)) + 1
		return
	bursts.append({"x": x, "y": y, "sx": x, "sy": y, "f": f, "by": by, "dir": dir, "placed": false, "z": f.z, "age": 0, "w": w, "points": int(by_who("points", who)), "col": Color(String(by_who("tones", who))).srgb_to_linear()})
	made["bursts"] = int(made.get("bursts", 0)) + 1


## A burst's place, once: the striking limb as drawn (limb: world x, DRAWN height, z; INF for none; lift: how far the pane draws the striker above the sim's height), when it is at the struck body: no further before him than star_reach, between his feet and just over his head.
## A limb that is past his near side as drawn is brought back to star_edge, so the star is not over his far half. Anything else (a shot, a limb not drawn) leaves it at his near side.
static func place(b: Dictionary, limb: Vector3, lift: float = 0.0) -> void:
	if bool(b.placed):
		return
	b.placed = true
	if not limb.is_finite():
		return
	var f = b.f
	var before: float = float(b.dir) * SimWrap.sdx(limb.x, f.x)      # how far before him the limb is
	var up: float = limb.y - lift - float(f.y)      # the body's own height to the limb: the lift onto what the pane draws is not part of it
	if before < -float(p("star_reach")) or before > float(p("star_reach")) or up < 0.0 or up > float(p("star_top")):
		return
	b.x = SimWrap.wrap(f.x - float(b.dir) * maxf(before, float(p("star_edge"))))
	b.y = limb.y
	b.limb = true


static func by_who(key: String, who: String):
	var t: Dictionary = p(key)
	return t.get(who, t["other"])


## A burst's strength and size at its age (ticks since the blow, the first drawn one 1): two ticks open, four held, three closing; nothing after.
static func star_look(age: int) -> Vector2:
	var i: int = age - 1
	var k: Array = p("star_k")
	if i < 0 or i >= k.size():
		return Vector2.ZERO
	return Vector2(float(k[i]), lerpf(0.6, 1.0, float(k[i])))


## Each struck body's deep outline tone while its knock lasts: struck fighter -> Color (the striker's tone, no brighter than deep_lum).
func deep_tones() -> Dictionary:
	var out: Dictionary = {}
	for f in jolts:
		var c: Color = Color(String(by_who("tones", String(jolts[f]["by"])))).srgb_to_linear()
		var lum: float = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
		var k: float = float(p("deep_lum")) / maxf(lum, 0.001)
		out[f] = Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0)).linear_to_srgb()
	return out


## One blow on the body standing at (x, y) (its feet), sent along dir, of weight w (0 light to 3 launch).
func _blow(S: SimState, x: float, y: float, z: float, dir: Vector2, w: int) -> void:
	var far: float = signf(dir.x) if dir.x != 0.0 else 1.0
	var back: float = float(p("back_z"))     # behind the body's far half, so nothing of this is ever over a face
	var at := Vector2(x + far * float(p("side_u")), y + float(p("mid_u")))
	_puff(S, 0, at.x + far * float(p("puff_r")[w]) * 0.8, at.y, z - back, float(p("puff_r")[w]), 1.0)
	var step: int = int(p("step"))
	if step >= 2 and _ground.is_valid():
		var g: float = _ground.call(x, z)
		if y - g < float(p("near_u")):
			var lie: int = int(p("chips")[w])
			var end: float = 20.0 + float(p("lie_u"))      # the pieces lie on the line between the ground under him and at the row's far end: a height is dear to work out (PaneWorld.ground_drawn)
			var g_end: float = _ground.call(SimWrap.wrap(at.x + far * end), z) if lie > 0 else g
			for i in range(lie):
				var c := _piece(at.x + far * (20.0 + float(p("lie_u")) * (float(i) + _hash()) / float(lie)), 0.0, z - back, w)
				c.y = lerpf(g, g_end, clampf(absf(SimWrap.sdx(x, c.x)) / (float(p("side_u")) + end), 0.0, 1.0)) + c.r * 0.5
				c.rot = (_hash() - 0.5) * 0.5
				chips.append(c)
			made["lying"] = int(made.get("lying", 0)) + lie
	if step >= 3 and w >= 2:
		var n: int = int(p("flying")[w - 2])
		var fan: float = deg_to_rad(float(p("fan_deg")))
		for i in range(n):
			var ang: float = dir.angle() + (float(i) / maxf(float(n - 1), 1.0) - 0.5) * 2.0 * fan + (_hash() - 0.5) * 0.2
			var sp: float = float(p("speed")[w]) * (0.65 + 0.7 * _hash())
			var c := _piece(at.x + cos(ang) * 20.0, at.y + sin(ang) * 20.0, z - back, w)
			c.vx = cos(ang) * sp
			c.vy = sin(ang) * sp
			c.spin = (_hash() - 0.5) * 6.0
			chips.append(c)
		made["flying"] = int(made.get("flying", 0)) + n
	while chips.size() > CAP:
		chips.pop_front()


func _piece(x: float, y: float, z: float, w: int) -> Mark:
	var c := Mark.new()
	c.x = SimWrap.wrap(x)
	c.y = y
	c.z = z
	c.r = float(p("chip_u")[w]) * (0.8 + 0.4 * _hash()) * 0.5
	c.rot = _hash() * TAU
	c.seed = _hash()
	return c


func _puff(S: SimState, key: int, x: float, y: float, z: float, r: float, flat: float) -> void:
	for m in puffs:
		if m.key == key and S.T - m.born < float(p("share_s")) and Vector2(SimWrap.sdx(m.x, x), y - m.y).length() < float(p("share_u")) + m.r:
			if m.age < float(p("grow_s")):
				m.r = maxf(m.r, r)      # a heavier blow while it is still rising makes it the bigger one
			made["fed"] = int(made.get("fed", 0)) + 1
			return
	var up: int = 0
	for m in puffs:
		if m.age < _life(m):
			up += 1
	if up >= int(p("puffs_max")):
		made["puffs_held"] = int(made.get("puffs_held", 0)) + 1
		return
	var q := Mark.new()
	q.key = key
	q.x = SimWrap.wrap(x)
	q.y = y
	q.z = z
	q.r = r
	q.flat = flat
	q.seed = _hash()
	q.born = S.T
	puffs.append(q)
	made["puff"] = int(made.get("puff", 0)) + 1


static func _life(m: Mark) -> float:
	return float(p("grow_s")) + float(p("hold_s")) * (1.8 if m.key == 2 else 1.0) + float(p("shrink_s"))


## How big a puff is drawn now, as a share of its radius: up over grow_s, held, down over shrink_s.
static func size_of(m: Mark) -> float:
	var grow: float = float(p("grow_s"))
	var out: float = float(p("shrink_s"))
	var life: float = _life(m)
	if m.age < grow:
		return lerpf(0.35, 1.0, m.age / grow)
	if m.age > life - out:
		return maxf(life - m.age, 0.0) / out
	return 1.0


## One tick. dt: the tick's seconds; frozen: a hit's stop, where chips crawl and nothing ages past its growth, so the blow can be read while the world stands still.
func step(S: SimState, dt: float, frozen: bool) -> void:
	var move: float = dt * (float(p("stop_k")) if frozen else 1.0)
	for b in bursts:
		b["age"] += 1
	bursts = bursts.filter(func(b): return int(b.age) < int(p("star_gap")))
	for f in jolts.keys():
		if finish_held(S, f):
			jolts[f]["still"] = true   # a finisher holds him on its fist (sim/director/finish.gd): he is drawn there, and stays unknocked when he leaves it
		jolts[f]["age"] += dt          # in a hit's stop too: the knock is what moves then
		if roundi(float(jolts[f]["age"]) / dt) >= int(p("jolt_ticks")):
			jolts.erase(f)
	var grow: float = float(p("grow_s"))
	for i in range(puffs.size() - 1, -1, -1):
		var q: Mark = puffs[i]
		q.age += dt if (not frozen or q.age < grow) else move
		if q.age >= _life(q) and S.T - q.born >= float(p("share_s")):
			puffs.remove_at(i)
	for i in range(chips.size() - 1, -1, -1):
		var c: Mark = chips[i]
		c.age += move
		if c.age >= float(p("chip_s")):
			chips.remove_at(i)
			continue
		if c.vx == 0.0 and c.vy == 0.0:
			continue          # landed
		c.vy -= float(p("gravity")) * move
		c.x = SimWrap.wrap(c.x + c.vx * move)
		c.y += c.vy * move
		c.rot += c.spin * move
		if _ground.is_valid() and c.vy < 0.0:
			if is_nan(c.floor) or fposmod(c.age, 0.1) < move:      # about every 6 ticks, as the debris asks (debris.gd)
				c.floor = _ground.call(c.x, c.z)
			var g: float = c.floor
			if c.y <= g + c.r * 0.6:
				c.y = g + c.r * 0.6
				c.vx = 0.0
				c.vy = 0.0
				c.spin = 0.0


## A finisher's stop holds this body on the striking fist.
static func finish_held(S: SimState, f) -> bool:
	return S.hordeOn and f.hd != null and DirFinish.held(f)


## Where each struck body is drawn from where it stands: struck fighter -> Vector3(x, 0, lean in radians), away from the blow. Out in two ticks, home by jolt_ticks. reduced: Reduced motion, half.
func jolt_offsets(dt: float, height: float, reduced: bool) -> Dictionary:
	var out: Dictionary = {}
	var n: float = float(p("jolt_ticks"))
	for f in jolts:
		var j: Dictionary = jolts[f]
		var a: float = roundf(float(j["age"]) / dt)
		var k: float = 0.7 if a <= 1.0 else (1.0 if a <= 2.0 else pow(clampf(1.0 - (a - 2.0) / (n - 2.0), 0.0, 1.0), 2.0))
		if reduced:
			k *= 0.5
		if bool(j.get("still", false)):
			k = 0.0
		var d: float = float(j["dir"])
		out[f] = Vector3(d * height * float(p("jolt_k")[j["w"]]) * k, 0.0, -d * float(p("jolt_lean")[j["w"]]) * k)
	return out


## A chip's size now (it shrinks away at the end of its time; it never fades).
static func chip_size(c: Mark) -> float:
	var life: float = float(p("chip_s"))
	return c.r * clampf((life - c.age) / 0.2, 0.0, 1.0)
