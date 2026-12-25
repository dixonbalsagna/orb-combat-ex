class_name VfxHorde
extends RefCounted
## Horde, first size: the effects side of three of its cues (Simulation's park docs/sim/pending/horde-first-size/, the design docs/design/horde-first-size.md; docs/vfx/horde-fx.md), and the aimed finisher's blow.
## Presentation only: it reads cues and fighters, never writes the sim; what it throws on the ground takes the debris pool's own streams. It does nothing until the horde's cues come, and they come only in a horde match, so with the
## horde's switch off nothing here runs and no picture changes. Drawn by shots_view.gd `_horde`.
##
##   the finish     `horde_finish` (actor the finished body, attacker the seat, text the way it is sent, stage the charge, cause "low" along the ground), at the blow. Two beats, one clear step over a juggle's
##                  hit: a few short hard strokes tight at the point of contact, held through the director's stop; then, the tick the body leaves (`launch`, or the spike's `juggle_slam`; the stop's length is the blow's own `n`, 0 for a shot, whose two beats fall together),
##                  a spray of streaks in the striker's lane colour toward where it goes, longer and more by the charge, and near the ground clods of its own earth and dust thrown the same way.
##                  The spike (`horde_blow` "start" with cause "spike", then `horde_slam`) throws the ground out to both sides where the body lands. No disc, ring, flash or marker; nothing comes back once gone.
##
##   the entrance   `horde_arrive` (actor the pack body, text its kind): the body streaks in from 40 bh away at 3.2 x flat out for 16 ticks. Two thin tapering streak bands trail it along the
##                  straight line it flies (head and hip height), in its own lane colour, gone as it slows. No disc, no flash.
##   the worn read  `horde_worn` (actor the seat, text half or quarter) and `horde_last` (actor the seat): while a seat's body is worn it sheds a few small motes in its lane colour that
##                  drift off the body and fall, more of them each stage (half, a quarter, the last legs). Never a bar, a ring or a marker over the fighter: the motes are behind and below
##                  him, and a still picture shows the same motes. `horde_up` and `horde_down` end it for that seat.
##   the fall       `horde_fall` (actor the pack body, text how it went): a puff of dust and three short low streaks where it fell, for a drop in place or a short send. A heavy's `launched` fall adds nothing: the launch
##                  and the world's own landing events (dust by biome, a splash over water) carry it. Nobody dies: no red, nothing fades or dissolves, the
##                  fallen body is Rendering's (it lies where it fell and is taken away once it is out of view).
## Rendering draws the pack bodies (horde-draw) and Animation the poses; this reads their places from the sim and draws behind them.

const DEFAULTS: Dictionary = {
	"arrive": {"life": 16.0, "trail_bh": 6.0, "band_w": 10.0, "head_k": 0.78, "hip_k": 0.42, "alpha": 0.7, "min_travel": 40.0},
	"worn": {"half_per_s": 4.0, "quarter_per_s": 8.0, "last_per_s": 14.0, "life_s": 0.9, "fall_bh": 0.9, "size": 10.0, "alpha": 0.75, "spread_bh": 0.5, "reduced_k": 0.5},
	"fall": {"life": 12.0, "streaks": 3.0, "streak_bh": 0.8, "puff_size": 22.0, "puff_life": 0.7, "alpha": 0.6},
	"half": {"spark_share": 0.45, "spark_min": 3.0, "speed_k": 0.7, "bolt_k": 0.6},
	"finish": {"life": 16.0, "streaks": [5.0, 7.0, 9.0], "len_bh": [2.6, 3.6, 4.8], "width": [14.0, 18.0, 23.0], "spread_deg": 34.0, "alpha": 0.8, "low_bh": 2.0, "late_ticks": 12.0, "mark_bh": [0.42, 0.5, 0.58], "mark_out": 6.0, "chunks": [6.0, 10.0, 14.0], "puffs": [4.0, 6.0, 9.0], "calm_k": 0.6, "calm_alpha": 0.55},
}

## One finishing blow's spray.
class Burst:
	var slot: int = 0
	var x: float = 0.0           # where the body was struck (world x, its middle's height, its depth)
	var y: float = 0.0
	var z: float = 0.0
	var dir: Vector2 = Vector2.RIGHT   # where it is sent (world x right, y up)
	var step: int = 0            # the charge, 0 to 2
	var age: float = 0.0
	var life: float = 16.0
	var col: Color = Color.WHITE
	var calm: bool = false
	var cx: float = 0.0          # the point of contact (between the two, at the waist: never over a face)
	var cy: float = 0.0
	var waited: int = 0          # ticks since the blow while the body still stands
	var stop: int = 0            # the director's stop (the blow's `n`)
	var gone: bool = false       # the body has left: the spray runs and `age` counts
	var low: bool = false        # its ground is thrown when it leaves
	var thrown: bool = false

## One pack body's entrance.
class Arrival:
	var slot: int = 0
	var sx: float = 0.0          # where it came in (world x, y at the cue)
	var sy: float = 0.0
	var age: float = 0.0
	var life: float = 16.0       # the design's 16 ticks: the whole entrance when the body has no horde state (a mock); for a horde body the entrance itself rules, up to ARRIVE_MAX_TICKS
	var col: Color = Color.WHITE
	var px: float = 0.0          # where the body was last tick (x, y), for its speed
	var py: float = 0.0
	var spd: float = 0.0         # units it moved in the last tick
	var peak: float = 0.0        # the most it has moved in a tick: the entrance's cruising speed

## The longest an entrance is followed (a horde body that is still arriving): well past the design's 16 ticks, so a slower arrival is drawn to its end.
const ARRIVE_MAX_TICKS: float = 90.0

## One fall's marks.
class Fall:
	var slot: int = 0
	var x: float = 0.0
	var y: float = 0.0
	var z: float = 0.0           # the body's depth
	var age: float = 0.0
	var life: float = 12.0
	var col: Color = Color.WHITE

var arrivals: Array = []
var falls: Array = []
var bursts: Array = []
var spikes: Dictionary = {}       # seat slot -> true: its blow in the air is a spike, so the landing answers
var calm: bool = false            # UI's Reduce flashing or Reduced motion (vfx_hub sets it)
var seen: Dictionary = {}       # pack slot -> Vector3(x, y, z): where its body stood at the end of the last tick it was in the fight (see _where)
var stage: Dictionary = {}       # seat slot -> how worn its body reads: 1 half, 2 a quarter, 3 the last legs (absent: not worn)
var made: Dictionary = {}        # for the checks: what was made, by kind
var shown: int = 0               # quads drawn last frame

static var _data: Dictionary = {}
static var _loaded: bool = false


## For the checks: the shipped file as a dictionary (empty when absent).
static func _json_for_test() -> Dictionary:
	var path := "res://data/vfx/horde.json"
	if not FileAccess.file_exists(path):
		return {}
	var v = JSON.parse_string(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


static func warm() -> void:
	if _loaded:
		return
	_loaded = true
	var path := "res://data/vfx/horde.json"
	if FileAccess.file_exists(path):
		var v = JSON.parse_string(FileAccess.get_file_as_string(path))
		if v is Dictionary:
			_data = v


## One number of a group (data/vfx/horde.json, with the shipped defaults when the file or a key is missing).
static func p(group: String, key: String) -> float:
	warm()
	var g = _data.get(group)
	if g is Dictionary and g.has(key):
		return float(g[key])
	return float(DEFAULTS[group][key])


## One number of a list, by the charge's step (the last one for a step past its end).
static func pa(group: String, key: String, i: int) -> float:
	warm()
	var g = _data.get(group)
	var list: Array = g[key] if g is Dictionary and g.has(key) else DEFAULTS[group][key]
	return float(list[clampi(i, 0, list.size() - 1)])


## The charge (`horde_finish` stage: 0 past the cap, 1 a tap or level 1, then 2, 3) as a step 0 to 2.
static func step_of(stage_no: int) -> int:
	return clampi(stage_no - 1, 0, 2)


## Where a finish sends the body (world x right, y up) from the cue's way and the side it goes to; "into" (something aimed at) takes the body's own flight when it has one.
static func way_dir(way: String, side: float, vx: float, vy: float) -> Vector2:
	match way:
		"up":
			return Vector2(0.0, 1.0)
		"upAway":
			return Vector2(side * 0.7, 0.714)
		"across":
			return Vector2(side, 0.08).normalized()
		"downAway":
			return Vector2(side * 0.75, -0.66).normalized()
	var v := Vector2(vx, vy)
	return v.normalized() if v.length() > 100.0 else Vector2(side, 0.0)


func reset() -> void:
	bursts.clear()
	spikes.clear()
	arrivals.clear()
	falls.clear()
	seen.clear()
	stage.clear()
	made.clear()
	shown = 0


## True when there is nothing to draw: with the horde off this is always so.
func idle() -> bool:
	return arrivals.is_empty() and falls.is_empty() and stage.is_empty() and bursts.is_empty()


## The horde moved a body from slot `from` to slot `to` (vfx_hub `_carry_slot`): an entrance streak still being drawn behind it goes along (without this it would end the tick its place reads as away). A fall's
## marks are laid at a point and need nothing; the worn motes are a seat's.
func carry_slot(from: int, to: int) -> void:
	# The remembered places change over, as the sim's bodies do: a body that landed in `to` on this same tick is named `from` in this tick's events, and its fall must still find where it stood.
	var was_from = seen.get(from)
	var was_to = seen.get(to)
	seen.erase(from)
	seen.erase(to)
	if was_from != null:
		seen[to] = was_from
	if was_to != null:
		seen[from] = was_to
	arrivals = arrivals.filter(func(a): return a.slot != to)
	for a in arrivals:
		if a.slot == from:
			a.slot = to


func step(S: SimState, frozen: bool) -> void:
	if frozen:
		return
	var i: int = 0
	while i < arrivals.size():
		var a: Arrival = arrivals[i]
		a.age += 1.0
		var gone: bool = a.slot < 0 or a.slot >= S.fighters.size() or S.fighters[a.slot].get("out") == true
		var over: bool = a.age >= a.life
		if not gone:
			var b = S.fighters[a.slot]
			var hd = b.get("hd")
			if hd != null:
				# A horde body is arriving while its phase is 1 (sim/director/horde.gd): the streak follows the entrance, whatever its speed, and ends when the body stops arriving.
				over = int(hd.phase) != 1 or a.age >= ARRIVE_MAX_TICKS
			a.spd = Vector2(SimWrap.sdx(a.px, float(b.x)), float(b.y) - a.py).length()
			a.peak = maxf(a.peak, a.spd)
			a.px = float(b.x)
			a.py = float(b.y)
		if over or gone:
			arrivals.remove_at(i)
		else:
			i += 1
	var j: int = 0
	while j < falls.size():
		var f: Fall = falls[j]
		f.age += 1.0
		if f.age >= f.life:
			falls.remove_at(j)
		else:
			j += 1
	var k: int = 0
	while k < bursts.size():
		var u: Burst = bursts[k]
		if not u.gone:
			u.waited += 1
			u.gone = float(u.waited) >= float(u.stop) + p("finish", "late_ticks")      # (only if neither leaving was ever told)
			k += 1
			continue
		u.age += 1.0
		if u.age >= u.life:
			bursts.remove_at(k)
		else:
			k += 1


## The ground's own answer to a finish, the tick its body leaves.
func _leavers(S: SimState, debris) -> void:
	for u: Burst in bursts:
		if u.gone and not u.thrown:
			u.thrown = true
			if u.low:
				_throw_ground(S, debris, u.x, u.z, u.dir, u.step)


func on_events(S: SimState, events: Array, reduced: bool, debris) -> void:
	for e in events:
		if String(e.type) == "launch" or (String(e.type) == "cue" and String(e.kind) == "juggle_slam"):
			for u: Burst in bursts:
				if u.slot == int(float(e.actor)):
					u.gone = true
			continue
		if String(e.type) != "cue":
			continue
		var k: String = String(e.kind)
		if not k.begins_with("horde_"):
			continue
		var slot: int = int(float(e.actor))
		match k:
			"horde_arrive":
				if slot >= 0 and slot < S.fighters.size():
					var a := Arrival.new()
					a.slot = slot
					a.sx = float(S.fighters[slot].x)
					a.sy = float(S.fighters[slot].y)
					a.px = a.sx
					a.py = a.sy
					a.life = p("arrive", "life")
					a.col = VfxPress.lane_of(S, slot)
					arrivals.append(a)
					made["arrive"] = int(made.get("arrive", 0)) + 1
			"horde_worn":
				stage[slot] = maxi(int(stage.get(slot, 0)), 2 if String(e.text) == "quarter" else 1)
				made["worn"] = int(made.get("worn", 0)) + 1
			"horde_last":
				stage[slot] = 3
				made["last"] = int(made.get("last", 0)) + 1
			"horde_up", "horde_down":
				stage.erase(slot)
			"horde_over":
				stage.clear()
				spikes.clear()
			"horde_finish":
				if slot >= 0 and slot < S.fighters.size():
					_finish(S, e, slot, debris)
			"horde_blow":
				if String(e.text) == "start":
					if String(_cause(e)) == "spike":
						spikes[slot] = true
					else:
						spikes.erase(slot)
				elif String(e.text) == "land" and spikes.has(slot) and _n(e) > 0:
					var body: int = _nearest_body(S, slot)
					if body >= 0:
						_finish(S, e, body, debris)
			"horde_slam":
				var seat: int = int(float(e.attacker))
				if spikes.has(seat) and slot >= 0 and slot < S.fighters.size():
					spikes.erase(seat)
					var down: Vector3 = _where(S, slot)
					made["spike"] = int(made.get("spike", 0)) + 1
					for side in [-1.0, 1.0]:
						_throw_ground(S, debris, down.x, down.z, Vector2(side * 0.6, 0.8), 2 if String(_cause(e)) == "B" else 1)
			"horde_fall":
				if String(e.text) == "launched":
					made["launched"] = int(made.get("launched", 0)) + 1      # a heavy launches it for real: the launch (reach.gd) and the world's landing (earth.gd: dust by biome, water.gd: a splash) carry it, so nothing is added here
				elif slot >= 0 and slot < S.fighters.size():
					var f := Fall.new()
					f.slot = slot
					var at: Vector3 = _where(S, slot)
					f.x = at.x
					f.y = at.y
					f.z = at.z
					f.life = p("fall", "life")
					f.col = VfxPress.lane_of(S, slot)
					falls.append(f)
					made["fall"] = int(made.get("fall", 0)) + 1
					if debris != null and int(debris.quality) > 0:
						debris.smoke(f.x, f.y + 10.0, f.z, p("fall", "puff_size"), p("fall", "puff_life"))
						made["puff"] = int(made.get("puff", 0)) + 1
	_remember(S)
	_leavers(S, debris)


static func _n(e) -> int:
	var v = e.get("n")
	return int(v) if v != null else 0


## The body a seat's blow is on: the nearest of the others (the blow's cue names the seat, not the body).
static func _nearest_body(S: SimState, seat: int) -> int:
	if seat < 0 or seat >= S.fighters.size():
		return -1
	var best: int = -1
	var near: float = 3.0 * VfxLook.BH
	for i in range(S.fighters.size()):
		var f = S.fighters[i]
		if i == seat or ("out" in f and f.out):
			continue
		var d: float = Vector2(SimWrap.sdx(float(S.fighters[seat].x), float(f.x)), float(f.y) - float(S.fighters[seat].y)).length()
		if d < near:
			near = d
			best = i
	return best


static func _cause(e) -> String:
	var c = e.get("cause")
	return String(c) if c != null else ""


## The finisher's blow: the spray from the body toward where it goes, and the ground's own when it is near the ground.
func _finish(S: SimState, e, slot: int, debris) -> void:
	var b = S.fighters[slot]
	var at: Vector3 = _where(S, slot)
	var seat: int = int(float(e.attacker))
	var spike: bool = String(e.kind) == "horde_blow"
	var side: float = 1.0
	if seat >= 0 and seat < S.fighters.size():
		var d: float = SimWrap.sdx(float(S.fighters[seat].x), at.x)
		side = signf(d) if absf(d) > 1.0 else signf(float(S.fighters[seat].face) + 0.001)
	var u := Burst.new()
	u.slot = slot
	u.x = at.x
	u.y = at.y + 0.5 * VfxLook.BH
	u.z = at.z
	u.dir = Vector2(0.0, -1.0) if spike else way_dir(String(e.text), side, float(b.vx), float(b.vy))
	u.stop = _n(e)
	u.gone = u.stop <= 0
	var st = e.get("stage")
	u.step = step_of(int(float(st)) if st != null else 1)
	u.life = p("finish", "life")
	u.col = VfxPress.lane_of(S, seat if seat >= 0 and seat < S.fighters.size() else slot)
	u.calm = calm
	var gap: float = 0.0
	if seat >= 0 and seat < S.fighters.size():
		gap = clampf(SimWrap.sdx(at.x, float(S.fighters[seat].x)), -0.6 * VfxLook.BH, 0.6 * VfxLook.BH)
	u.cx = SimWrap.wrap(at.x + 0.5 * gap)
	u.cy = at.y + 0.45 * VfxLook.BH
	u.low = _cause(e) == "low" or at.y - WorldTerrain.groundY(S, at.x) < p("finish", "low_bh") * VfxLook.BH
	bursts.append(u)
	made["finish"] = int(made.get("finish", 0)) + 1


## Clods of the ground's own earth and its dust, thrown from the ground under (x, z) the way `dir` goes (never downward: it is the ground that moves).
func _throw_ground(S: SimState, debris, x: float, z: float, dir: Vector2, step_no: int) -> void:
	if debris == null:
		return
	var gy: float = WorldTerrain.groundY(S, x)
	var share: float = (p("finish", "calm_k") if calm else 1.0) * (0.5 if int(debris.quality) <= 0 else 1.0)
	var sws: float = sqrt(SimConst.WS)
	var tones: Array = VfxEarth.tones_for_surface("soil", x)
	var biome: String = VfxPalette.biome_key(x)
	var nc: int = int(round(pa("finish", "chunks", step_no) * share))
	for k in range(nc):
		var u1: float = _unit(k * 7 + step_no + 1)
		var u2: float = _unit(k * 11 + 3)
		var sp: float = (380.0 + 320.0 * u1) * sws
		var vx: float = dir.x * sp * (0.6 + 0.6 * u2) + (u2 - 0.5) * 160.0 * sws
		var vy: float = maxf(dir.y, 0.0) * sp * 0.7 + (260.0 + 380.0 * u2) * sws
		debris.chunk(x + dir.x * 60.0 * u1, gy + 6.0, z + 6.0, vx, vy, 9.0 + 9.0 * u1, 0.8 + 0.6 * u2, tones, 2, 10.0)
		made["clod"] = int(made.get("clod", 0)) + 1
	var np: int = int(round(pa("finish", "puffs", step_no) * share))
	for k in range(np):
		var u3: float = _unit(k * 13 + 7)
		debris.dust_puff(biome, x + dir.x * float(k) * 34.0, gy + 8.0 + 14.0 * u3, z + 4.0 + 18.0 * u3, dir.x * (90.0 + 34.0 * float(k)) * sws, (30.0 + 50.0 * u3) * sws, 20.0, 58.0 + 10.0 * float(step_no), 0.8 + 0.4 * u3, k % 3)
		made["dust"] = int(made.get("dust", 0)) + 1


## Where a falling body is.On a drop and on a sent body's landing the sim sends `horde_fall` and then, in the same tick, takes the body away and parks it far overhead (sim/director/horde.gd `_away`), so the
## body itself no longer says. Then it is where it stood at the end of the last tick: the same place Rendering leaves the fallen body's picture (sim_host `_horde_events`). A body still in the fight (a medium's
## send, the tick it is hit) is read as it is.
func _where(S: SimState, slot: int) -> Vector3:
	var b = S.fighters[slot]
	if b.get("out") != true:
		return Vector3(float(b.x), float(b.y), float(b.z))
	if seen.has(slot):
		return seen[slot]
	return Vector3(float(b.x), WorldTerrain.groundY(S, float(b.x)), 0.0)      # never seen standing (felled on the tick it came): on the ground under it


## Once a tick, after the cues: where every pack body in the fight stands. Outside a horde match there are none.
func _remember(S: SimState) -> void:
	if S.get("hordeOn") != true:
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		var b = S.fighters[k]
		if b.out:
			seen.erase(k)
		else:
			seen[k] = Vector3(float(b.x), float(b.y), float(b.z))


## How many motes a worn seat sheds at once: the rate a second times a mote's life, so the picture holds the same count however long it has been going.
static func mote_count(st: int, reduced: bool) -> int:
	var per_s: float = p("worn", "half_per_s") if st == 1 else (p("worn", "quarter_per_s") if st == 2 else p("worn", "last_per_s"))
	if reduced:
		per_s *= p("worn", "reduced_k")
	return maxi(1, int(round(per_s * p("worn", "life_s"))))


## One mote of a worn seat at the sim's clock: a pure function of the slot, the mote's number and the clock (no random number, and the same picture on the same tick), as
## [phase 0..1, sideways offset in body heights, start height in body heights]. The mote rises a little and falls.
static func mote_at(slot: int, j: int, count: int, clock: float) -> Vector3:
	var life: float = maxf(p("worn", "life_s"), 0.1)
	var ph: float = fposmod(clock / life + float(j) / float(maxi(count, 1)) + _unit(slot * 31 + j * 7), 1.0)
	var u: float = _unit(slot * 17 + j * 13 + 5)
	var spread: float = p("worn", "spread_bh")
	var side: float = (-1.0 if u < 0.5 else 1.0) * (0.55 + 0.45 * absf(u * 2.0 - 1.0)) * spread      # off to a side of the body, never behind its middle where it would be hidden
	var h0: float = 0.35 + 0.5 * _unit(slot * 11 + j * 3 + 2)
	return Vector3(ph, side, h0)


## The flurry rule's half (Game Design, rulings 2026-12-11 section 7; Encounter's cue `horde_blow` "half": actor the seat that struck, source the body's keys): a light that counted half on a bruiser or a
## speedster is drawn lighter, so the player can tell the blow counted less: a smaller spark than a whole light's, nothing on the fighters (no glow, outline or marker). The sim sends the cue right after the hit
## (the spark, shake and damage events of the blow come first, in that order), so each half cue names the nearest blow of its seat before it in the tick's list.
## `lighten` returns the events the reference consumer should see: copies of those sparks with a share of the bits at a share of the speed. The sim's own events are never touched (Audio and the hash read the
## originals). With the flurry rule off no cue comes and the list is returned as it was.
static func lighten(events: Array) -> Array:
	var cues: Array = []
	for i in range(events.size()):
		var e = events[i]
		if String(e.type) == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "half":
			cues.append(i)
	if cues.is_empty():
		return events
	var out: Array = events.duplicate()
	var share: float = p("half", "spark_share")
	var floor_n: int = int(p("half", "spark_min"))
	var spd_k: float = p("half", "speed_k")
	for ci in cues:
		var seat: int = int(events[ci].actor)
		var hit: int = -1                      # the blow it belongs to: the nearest damage of this seat before the cue
		for j in range(ci - 1, -1, -1):
			var d = events[j]
			if String(d.type) == "damage" and int(d.attacker) == seat:
				hit = j
				break
		if hit < 0:
			continue
		var hx: float = float(events[hit].x)
		var hy: float = float(events[hit].y)
		for j in range(hit - 1, maxi(hit - 12, -1), -1):
			var s = events[j]
			var tp: String = String(s.type)
			if tp == "damage" or (tp == "cue" and String(s.kind) == "horde_blow"):
				break                          # the blow before this one: its sparks are its own
			if tp != "spark" or out[j] != s:
				continue                       # (already lightened by another cue)
			if absf(SimWrap.sdx(hx, float(s.x))) > HALF_NEAR_X or absf(float(s.y) - hy) > HALF_NEAR_Y:
				continue
			out[j] = _lighter(s, share, floor_n, spd_k)
	return out


const HALF_NEAR_X: float = 120.0       # a blow's own sparks are made at its contact: this near the damage event, sideways
const HALF_NEAR_Y: float = 200.0       # ... and in height (the damage event sits on the body, the sparks on its chest)


static func _lighter(s, share: float, floor_n: int, spd_k: float):
	var c := SimState.FxEvent.new()
	for pr in s.get_property_list():
		if int(pr["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			c.set(pr["name"], s.get(pr["name"]))
	c.n = clampi(int(round(float(s.n) * share)), mini(floor_n, int(s.n)), int(s.n))
	c.spd = float(s.spd) * spd_k
	return c


## The shots that counted half this tick, by shot id (a bolt on a grunt inside a flurry counts as a light and is said the same way): the shot's hit is drawn smaller (shots.gd `_on_hit`). A half cue
## belongs to the nearest `shot_hit` of its seat before it in the list, if no melee blow of that seat sits closer.
static func half_shots(events: Array) -> Dictionary:
	var got: Dictionary = {}
	for i in range(events.size()):
		var e = events[i]
		if String(e.type) != "cue" or String(e.kind) != "horde_blow" or String(e.text) != "half":
			continue
		for j in range(i - 1, -1, -1):
			var d = events[j]
			if String(d.type) == "damage" and int(d.attacker) == int(e.actor):
				break                          # a melee blow of this seat is nearer: the cue is its
			if String(d.type) == "shot_hit" and int(d.actor) == int(e.actor):
				got[int(d.id)] = true
				break
	return got


## A fixed number in 0..1 from an integer: the mote's own place in its cycle (not a random draw: the same every time).
static func _unit(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + 4.1414) * 43758.5453, 1.0)
