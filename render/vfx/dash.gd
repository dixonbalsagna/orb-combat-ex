class_name VfxDash
extends RefCounted
## A move too fast to see leaves a drawn record of where it went, and the record outlasts the move (docs/vfx/speed-effects-options.md, option A; Orb's playtest of 15 December, item 1; the
## stand-in's spec, docs/ep/proposals/ground-speed-view-2026-12-16.md). For a player's Pile-On lunge and the Versus zip's way in and way out:
##   copies   solid copies of the body's real pose, left along the path (where he took off, then about a third and two thirds of the way), popping off back to front after he arrives
##   tracer   one hard tapered line from where he left to where he is, pulled into him after he arrives
## and for the one pack body whose blow is aimed at a player, from its wind-up:
##   threat   one short tracer behind it, pointing the way it is coming
## and, behind a fourth switch (`full`, the speed pick's third step: docs/vfx/speed-pick.md), the rest of the pick:
##   cross    the body's pose smeared back along its flight (a solid hard-edged sweep of its own limbs, behind the real body, which is still drawn whole) and a few hard speed lines running with it
##   leave    a small hard-edged burst where he took off, and dust where that is on the ground
##   land     a small hard-edged burst at the contact for a few ticks, and dust where that is on the ground; `land_hook` is the place Rendering's cracked ground will hang
## This file keeps the paths and the timing and reads the sim only; dash_view.gd draws them from the body as it is actually drawn. Each of the three has its own switch (data/vfx/dash.json,
## and the words --dash= / ?dash= where the game honours its bypass words). Presentation only: it draws no random number and writes nothing.

const DEFAULTS: Dictionary = {
	"switches": {"copies": true, "tracer": true, "threat": true, "full": false, "smear": true, "lines": true, "burst": true, "dust": true},
	"dash": {"copies": 3.0, "mark_2": 0.36, "mark_3": 0.68, "short_bh": 1.2, "wait_max": 40.0, "hold": 4.0, "pop_step": 3.0, "retract": 6.0, "keep_back": 28.0,
		"copy_dark": 0.18, "older_dark": 0.14, "tracer_w": 17.0, "tracer_tail_w": 2.0, "tracer_core": 0.34, "tracer_lighten": 0.25, "tracer_y": 40.0, "tracer_min_bh": 0.6,
		"threat_w": 13.0, "threat_tail_w": 1.5, "threat_min_bh": 1.6, "threat_y": 40.0},
	"full": {"smear_ticks": 2.0, "smear_max_bh": 2.5, "smear_min": 12.0, "smear_dark": 0.35, "smear_taper": 0.35, "lines": 4, "line_w": 3.0, "line_min_bh": 2.5, "line_max_bh": 5.0, "line_spread_bh": 1.1,
		"line_dark": 0.3, "burst_ticks": 2, "burst_start": 0, "burst_r_bh": 0.9, "burst_rays": 6, "burst_ray_w": 6.0, "burst_ring": 0.14, "burst_dark": 0.0, "burst_y": 40.0, "ground_bh": 1.0, "dust_n": 3},
}
const WARN_TICKS: int = 90       # a threat that never ends on its own (a body carried away) is dropped

class Leg:
	var slot: int = 0               # the fighter who moves (a player), or the pack body's slot for a threat
	var at_slot: int = -1           # a threat: the player its blow is aimed at
	var kind: String = "lunge"      # lunge, zip_in, zip_out or threat
	var state: String = "wait"      # wait (winding up), fly, done
	var f: Object = null            # the fighter (SimState.Fighter; a stub in the tests)
	var id: int = 0                 # rises with every leg, for the view's kept copies
	var age: int = 0                # ticks in this state
	var path: PackedVector3Array = PackedVector3Array()   # one point a tick from the take-off: (wrapped x, y, z)
	var run: PackedFloat32Array = PackedFloat32Array()    # the distance along the path at each point
	var plan: float = 0.0           # the distance it set out to cover
	var due: int = 0                # a threat: the tick its blow lands

	func length() -> float:
		return run[run.size() - 1] if run.size() > 0 else 0.0

var legs: Array = []                # Leg: at most one player leg a slot, and one threat a player
var made: Dictionary = {}           # counters by kind, for the tests
var copies_on: bool = true
var tracer_on: bool = true
var threat_on: bool = true
var full_on: bool = false           # the rest of the pick (smear, speed lines, bursts, dust); off in the data until Orb has chosen by feel
var smear_on: bool = true           # its four parts, each with a switch of its own (they count only while full_on is)
var lines_on: bool = true
var burst_on: bool = true
var dust_on: bool = true
var asks: Array = []                # dust the hub is to lay this tick: {x, y, z, slot, col} where y is the ground (the hub empties it)
var land_hook: Callable = Callable()   # called as (x, ground_y, z, slot, kind) when a move ends on the ground; Rendering's cracked ground hangs here. Nothing is bound today
var copies_cap: Array = [3, 3]      # per player slot: how many of the copies the ghost budget leaves (ghost_tally.gd)
var _next_id: int = 1

static var _data: Dictionary = {}
static var _loaded: bool = false


static func warm() -> void:
	if _loaded:
		return
	_loaded = true
	var path := "res://data/vfx/dash.json"
	if FileAccess.file_exists(path):
		var v = JSON.parse_string(FileAccess.get_file_as_string(path))
		if v is Dictionary:
			_data = v


static func p(key: String) -> float:
	warm()
	var g = _data.get("dash")
	if g is Dictionary and g.has(key):
		return float(g[key])
	return float(DEFAULTS["dash"][key])


## A number of the full pick.
static func fp(key: String) -> float:
	warm()
	var g = _data.get("full")
	if g is Dictionary and g.has(key):
		return float(g[key])
	return float(DEFAULTS["full"][key])


static func switch_data(key: String) -> bool:
	warm()
	var g = _data.get("switches")
	if g is Dictionary and g.has(key):
		return bool(g[key])
	return bool(DEFAULTS["switches"][key])


## The words for trying it (`--dash=` on the command line, `?dash=` on a page), only where the game honours its bypass words (UiHud.bypass_allowed): "off", "all", or a list of copies,
## tracer and threat. "" when there is no word.
static func word() -> String:
	if not UiHud.bypass_allowed():
		return ""
	if OS.has_feature("web"):
		var v = JavaScriptBridge.eval("new URLSearchParams(location.search).get('dash') || ''", true)
		return str(v)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--dash="):
			return a.substr(7)
	return ""


## The three switches from the data, then from a word if there is one.
func set_switches(w: String = "") -> void:
	copies_on = switch_data("copies")
	tracer_on = switch_data("tracer")
	threat_on = switch_data("threat")
	full_on = switch_data("full")
	smear_on = switch_data("smear")
	lines_on = switch_data("lines")
	burst_on = switch_data("burst")
	dust_on = switch_data("dust")
	if w == "":
		return
	var list: PackedStringArray = w.to_lower().split(",", false)
	copies_on = list.has("copies") or list.has("all") or list.has("pick")
	tracer_on = list.has("tracer") or list.has("all") or list.has("pick")
	threat_on = list.has("threat") or list.has("all") or list.has("pick")
	full_on = list.has("full") or list.has("pick")
	# "-smear", "-lines", "-burst", "-dust" leave one part of the full pick out (the words that tell which part a reading comes from)
	smear_on = not list.has("-smear")
	lines_on = not list.has("-lines")
	burst_on = not list.has("-burst")
	dust_on = not list.has("-dust")


## The speed pick's three steps (Orb's dial): 0 off, 1 copies, tracer and the incoming blow's tracer (the game as it plays today), 2 the full pick.
func set_level(n: int) -> void:
	copies_on = n >= 1
	tracer_on = n >= 1
	threat_on = n >= 1
	full_on = n >= 2


func level() -> int:
	if full_on:
		return 2
	return 1 if (copies_on or tracer_on or threat_on) else 0


func on() -> bool:
	return copies_on or tracer_on or threat_on or full_on


func reset() -> void:
	legs.clear()
	asks = []
	made = {}
	copies_cap = [3, 3]
	_next_id = 1
	warm()
	set_switches(word())


## The player leg of a slot, or null.
func of(slot: int) -> Leg:
	for l: Leg in legs:
		if l.kind != "threat" and l.slot == slot:
			return l
	return null


## The threat aimed at a player, or null.
func threat_at(player: int) -> Leg:
	for l: Leg in legs:
		if l.kind == "threat" and l.at_slot == player:
			return l
	return null


## Whether this slot's Versus zip travel is drawn here (so zip.gd's own smear, wire echoes and bands are not drawn as well).
func covers_copies(slot: int) -> bool:
	if not copies_on:
		return false
	var l: Leg = of(slot)
	return l != null and (l.kind == "zip_in" or l.kind == "zip_out")


func covers_tracer(slot: int) -> bool:
	if not tracer_on:
		return false
	var l: Leg = of(slot)
	return l != null and (l.kind == "zip_in" or l.kind == "zip_out")


## Rendering's thin outline after-images of a fighter whose move leaves solid copies are not drawn as well (the ghost budget is five a fighter, and the outlines alone are five): the
## fx `after` events of a moving leg, told from other after-images by the colour and the place.
func mutes(e) -> bool:
	if not copies_on or String(e.type) != "after":
		return false
	for l: Leg in legs:
		if l.kind == "threat" or l.state != "fly" or l.f == null:
			continue
		if String(e.col) == String(l.f.aura) and absf(SimWrap.sdx(float(e.x), float(l.f.x))) < 500.0 and absf(float(e.y) - float(l.f.y)) < 500.0:
			return true
	return false


## Where along its path each copy stands: the take-off, then about a third and two thirds of the way. A move too short to show them leaves the take-off copy alone.
static func marks(plan: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0])
	if plan >= p("short_bh") * VfxLook.BH:
		out.append(plan * p("mark_2"))
		out.append(plan * p("mark_3"))
	var n: int = clampi(int(p("copies")), 1, 3)
	while out.size() > n:
		out.remove_at(out.size() - 1)
	return out


## Which of a leg's copies are up now (indexes into marks(), the oldest first): each once the body has passed its place, and after it arrives they go one at a time, back to front, the
## first after `hold` ticks and then every `pop_step`.
func copies_up(l: Leg) -> PackedInt32Array:
	var out := PackedInt32Array()
	if not copies_on or l.kind == "threat" or l.state == "wait":
		return out
	var m: PackedFloat32Array = marks(l.plan)
	var cap: int = int(copies_cap[l.slot]) if l.slot >= 0 and l.slot < 2 else 3
	for i in range(m.size()):
		if l.length() < m[i] or l.length() <= 0.0:
			continue
		if l.state == "done" and float(l.age) >= p("hold") + float(i) * p("pop_step"):
			continue
		out.append(i)
	while out.size() > cap:
		out.remove_at(0)
	return out


## How many copies the ghost tally counts for a player's slot now.
func copies_alive(slot: int) -> int:
	var l: Leg = of(slot)
	return copies_up(l).size() if l != null else 0


## The stretch of a leg's path the tracer covers now, as distances along it: [tail, head]; empty when there is none. It reaches from the take-off to the body, and after he arrives its tail
## is pulled into him over `retract` ticks (with reduced motion it stays and goes at once when those ticks are up).
func tracer_span(l: Leg, reduced: bool) -> PackedFloat32Array:
	if not tracer_on or l.kind == "threat" or l.state == "wait" or l.length() < p("tracer_min_bh") * VfxLook.BH:
		return PackedFloat32Array()
	var head: float = l.length()
	if l.state != "done":
		return PackedFloat32Array([0.0, head])
	var u: float = float(l.age) / p("retract")
	if u >= 1.0:
		return PackedFloat32Array()
	return PackedFloat32Array([0.0 if reduced else head * u, head])


## The point a distance along a leg's path (x is unwrapped from the path's first point, so it can be compared with it).
static func point_at(l: Leg, dist: float) -> Vector3:
	if l.path.is_empty():
		return Vector3.ZERO
	var x0: float = l.path[0].x
	var i: int = 1
	while i < l.run.size() and l.run[i] < dist:
		i += 1
	if i >= l.run.size():
		var e: Vector3 = l.path[l.path.size() - 1]
		return Vector3(x0 + SimWrap.sdx(x0, e.x), e.y, e.z)
	var a: Vector3 = l.path[i - 1]
	var b: Vector3 = l.path[i]
	var seg: float = maxf(l.run[i] - l.run[i - 1], 1e-6)
	var t: float = clampf((dist - l.run[i - 1]) / seg, 0.0, 1.0)
	var ax: float = x0 + SimWrap.sdx(x0, a.x)
	return Vector3(ax + SimWrap.sdx(a.x, b.x) * t, lerpf(a.y, b.y, t), lerpf(a.z, b.z, t))


static func _add(l: Leg, f) -> void:
	var q := Vector3(float(f.x), float(f.y), float(f.z))
	if l.path.is_empty():
		l.path.append(q)
		l.run.append(0.0)
		return
	var a: Vector3 = l.path[l.path.size() - 1]
	var d: float = Vector2(SimWrap.sdx(a.x, q.x), q.y - a.y).length()
	if d < 0.5:
		return
	l.path.append(q)
	l.run.append(l.run[l.run.size() - 1] + d)


func _new_leg(slot: int, f, kind: String) -> Leg:
	for i in range(legs.size() - 1, -1, -1):
		if legs[i].kind != "threat" and legs[i].slot == slot:
			legs.remove_at(i)
	var l := Leg.new()
	l.slot = slot
	l.f = f
	l.kind = kind
	l.id = _next_id
	_next_id += 1
	_add(l, f)
	legs.append(l)
	made[kind] = int(made.get(kind, 0)) + 1
	return l


## Once a tick, after the sim's step. `events` carry the two cues: horde_lunge (actor: the player who lunges) and horde_wind (actor: the pack body winding up; text: the keys of the player
## it is aimed at).
func step(S: SimState, events: Array, frozen: bool) -> void:
	if not on():
		legs.clear()
		return
	for e in events:
		if String(e.type) != "cue":
			continue
		var kind: String = String(e.kind)
		var slot: int = int(e.actor)
		if slot < 0 or slot >= S.fighters.size():
			continue
		if kind == "horde_lunge" and slot < 2 and (copies_on or tracer_on or full_on):
			_new_leg(slot, S.fighters[slot], "lunge")
		elif kind == "horde_wind" and threat_on:
			_threat(S, slot, String(e.text))
	if copies_on or tracer_on or full_on:
		_zips(S)
	var i: int = 0
	while i < legs.size():
		var l: Leg = legs[i]
		if not frozen:
			l.age += 1
		var gone: bool = false
		match l.kind:
			"threat":
				gone = _step_threat(S, l)
			"lunge":
				gone = _step_lunge(S, l)
			_:
				if l.state == "done":
					gone = _spent(l)
		if gone:
			legs.remove_at(i)
		else:
			i += 1


## A finished leg with nothing left to draw.
func _spent(l: Leg) -> bool:
	var keep: float = maxf(p("hold") + 2.0 * p("pop_step"), p("retract"))
	if full_on:
		keep = maxf(keep, fp("burst_ticks") + 2.0)
	return l.state == "done" and float(l.age) >= keep


## A lunge: the wind-up (the place he stands is the take-off), the flight while he is in a rush, then done.
func _step_lunge(S: SimState, l: Leg) -> bool:
	var rushing: bool = l.f.rush != null
	match l.state:
		"wait":
			if rushing:
				var from: Vector3 = l.path[l.path.size() - 1]
				var r = l.f.rush
				var tx: float = float(r.tgt.x) + float(r.off) if r.tgt != null else float(l.f.x)
				var ty: float = float(r.tgt.y) if r.tgt != null else float(l.f.y)
				l.state = "fly"
				l.age = 0
				_add(l, l.f)
				l.plan = Vector2(SimWrap.sdx(from.x, tx), ty - from.y).length()
				_took_off(S, l)
			else:
				# still winding up: the take-off is wherever he is now
				l.path[0] = Vector3(float(l.f.x), float(l.f.y), float(l.f.z))
				return float(l.age) > p("wait_max")
		"fly":
			_add(l, l.f)
			if not rushing:
				l.state = "done"
				l.age = 0
				_landed(S, l)
		"done":
			return _spent(l)
	return false


## The ground's height under a point when the point is within `ground_bh` body heights of it, else -1e9.
static func ground_under(S: SimState, p: Vector3) -> float:
	var g: float = WorldTerrain.groundY(S, p.x)
	return g if p.y - g <= fp("ground_bh") * VfxLook.BH else -1e9


func _took_off(S: SimState, l: Leg) -> void:
	if not (full_on and dust_on):
		return
	var at: Vector3 = l.path[0]
	var g: float = ground_under(S, at)
	if g > -1e8:
		asks.append({"x": at.x, "y": g, "z": at.z, "slot": l.slot, "col": String(l.f.aura)})


func _landed(S: SimState, l: Leg) -> void:
	if l.path.is_empty() or l.kind == "threat":
		return
	var at: Vector3 = l.path[l.path.size() - 1]
	var g: float = ground_under(S, at)
	if g < -1e8:
		return
	if full_on and dust_on:
		asks.append({"x": at.x, "y": g, "z": at.z, "slot": l.slot, "col": String(l.f.aura)})
	if land_hook.is_valid():
		land_hook.call(at.x, g, at.z, l.slot, l.kind)


## The smear of a body in flight: the way it is going (the last tick of its path) and how far its limbs are swept back, in units; len 0 when there is none.
func smear(l: Leg) -> Dictionary:
	var out := {"dir": Vector2(1.0, 0.0), "len": 0.0}
	if not (full_on and smear_on) or l.kind == "threat" or l.state != "fly" or l.path.size() < 2:
		return out
	var a: Vector3 = l.path[l.path.size() - 2]
	var b: Vector3 = l.path[l.path.size() - 1]
	var d := Vector2(SimWrap.sdx(a.x, b.x), b.y - a.y)
	var step_len: float = d.length()
	if step_len <= 0.0:
		return out
	var ln: float = clampf(step_len * fp("smear_ticks"), 0.0, fp("smear_max_bh") * VfxLook.BH)
	if ln >= fp("smear_min"):
		out["dir"] = d / step_len
		out["len"] = ln
	return out


## The way a leg is going now: the unit direction of its last tick of travel, or zero when it moved less than `smear_min` units (the speed lines need no more than this).
func heading(l: Leg) -> Vector2:
	if l.path.size() < 2:
		return Vector2.ZERO
	var a: Vector3 = l.path[l.path.size() - 2]
	var b: Vector3 = l.path[l.path.size() - 1]
	var d := Vector2(SimWrap.sdx(a.x, b.x), b.y - a.y)
	return d.normalized() if d.length() >= fp("smear_min") else Vector2.ZERO


## How many ticks ago the body was at the place `dist` along the leg's path (0 the newest point): the path has a point a tick, so this is the kept pose that stands at that mark (Animation's press_pose(back)).
func ticks_back(l: Leg, dist: float) -> int:
	var j: int = 1
	while j < l.run.size() and l.run[j] < dist:
		j += 1
	return maxi(l.path.size() - 1 - mini(j, l.path.size() - 1), 0)


## The burst a leg shows: `at` 0 for the take-off, 1 for the contact. Returns the tick into it, or -1 when there is none. Each is `burst_ticks` ticks, the contact's held still through a hit-stop (the leg's clock does).
func burst(l: Leg, at: int) -> int:
	if not (full_on and burst_on) or l.kind == "threat":
		return -1
	var n: float = fp("burst_ticks")
	if at == 0:
		if fp("burst_start") < 0.5:
			return -1
		return l.age if (l.state == "fly" and float(l.age) < n and l.length() > 0.0) else -1
	return l.age if (l.state == "done" and float(l.age) < n) else -1


## Whether the speed lines run with this move: while it flies and for one tick after.
func lines_up(l: Leg) -> bool:
	if not (full_on and lines_on) or l.kind == "threat":
		return false
	return l.state == "fly" or (l.state == "done" and l.age < 1)


## A leg that has just come to rest, as the braced pose's cue: the ticks since he stopped (Animation reads it to hold a braced pose for a few ticks; docs/vfx/speed-pick.md). -1 when the slot has no such leg.
func braced_ticks(slot: int) -> int:
	var l: Leg = of(slot)
	if l == null or l.state != "done" or l.kind == "threat":
		return -1
	return l.age


## The Versus zip: its way in and its way out are each a leg, read from the director (DirZip.read: tell, in, reach, out).
func _zips(S: SimState) -> void:
	for slot in range(mini(2, S.fighters.size())):
		var f = S.fighters[slot]
		# DirZip.read sizes the fighter's integers if the sim has not: a read here would change a hashed array (a view must not write the sim). A fighter whose array is not sized has never zipped.
		if f.act.dirI.size() < DirZip.END:
			continue
		var r: Dictionary = DirZip.read(S, f)
		var phase: String = String(r.get("phase", ""))
		var l: Leg = of(slot)
		var kind: String = "zip_out" if phase == "out" else "zip_in"
		if phase == "tell":
			if l == null or l.kind != "zip_in" or l.state == "done":
				_new_leg(slot, f, "zip_in")
			else:
				l.path[0] = Vector3(float(f.x), float(f.y), float(f.z))
		elif phase == "in" or phase == "out":
			if l == null or l.kind != kind or l.state == "done":
				l = _new_leg(slot, f, kind)
			if l.state == "wait":
				l.state = "fly"
				l.age = 0
				_took_off(S, l)
			if l.plan <= 0.0:
				l.plan = _zip_plan(S, l, r, kind)   # set once: the copies' places never move after
			_add(l, f)
		elif l != null and (l.kind == "zip_in" or l.kind == "zip_out") and l.state != "done":
			if l.state == "wait":
				legs.erase(l)
			else:
				_add(l, f)
				l.state = "done"
				l.age = 0
				_landed(S, l)


## How far a zip's leg means to go: on the way in, to just short of the rival; on the way out, to the director's exit point when it has said one, else a short way.
func _zip_plan(S: SimState, l: Leg, r: Dictionary, kind: String) -> float:
	var from: Vector3 = l.path[0]
	if kind == "zip_in" and S.fighters.size() > 1:
		var o = S.fighters[1 - l.slot]
		return maxf(Vector2(SimWrap.sdx(from.x, float(o.x)), float(o.y) - from.y).length() - VfxLook.BH * 0.6, 1.0)
	if String(r.get("exit", "")) != "":
		var d: float = Vector2(SimWrap.sdx(from.x, float(r.get("x", from.x))), float(r.get("y", from.y)) - from.y).length()
		if d > 1.0:
			return d
	return 4.0 * VfxLook.BH


## A pack body starts to wind up at a player: one tracer a player, on the blow that lands first.
func _threat(S: SimState, slot: int, keys: String) -> void:
	var player: int = -1
	for i in range(mini(2, S.fighters.size())):
		if String(S.fighters[i].keys) == keys:
			player = i
	var f = S.fighters[slot]
	if player < 0 or slot < 2 or f.hd == null:
		return
	var due: int = int(f.hd.at)
	var have: Leg = threat_at(player)
	if have != null:
		if have.state != "done" and have.due <= due:
			return
		legs.erase(have)
	var l := Leg.new()
	l.kind = "threat"
	l.slot = slot
	l.at_slot = player
	l.f = f
	l.id = _next_id
	l.due = due
	l.state = "fly"
	_next_id += 1
	_add(l, f)
	legs.append(l)
	made["threat"] = int(made.get("threat", 0)) + 1


## True when the threat is over: the body left its wind-up (the blow landed, was spoiled, or it was felled), or it went too long.
func _step_threat(S: SimState, l: Leg) -> bool:
	if not threat_on or l.f.hd == null or int(l.f.hd.phase) != 3 or bool(l.f.out) or l.age > WARN_TICKS:
		return true
	_add(l, l.f)
	return false


## The threat tracer's two ends in the world, [tail, head]: behind the body on the line away from the player it is coming for, at least `threat_min_bh` long, longer if it has come further.
func threat_ends(S: SimState, l: Leg) -> Array:
	var f = l.f
	var o = S.fighters[l.at_slot]
	var head := Vector3(float(f.x), float(f.y), float(f.z))
	var away := Vector2(SimWrap.sdx(float(o.x), float(f.x)), float(f.y) - float(o.y))
	if away.length() < 1.0:
		away = Vector2(1.0, 0.0)
	away = away.normalized()
	var came: float = l.length()
	var ln: float = maxf(came, p("threat_min_bh") * VfxLook.BH)
	return [Vector3(head.x + away.x * ln, head.y + away.y * ln, head.z), head]
