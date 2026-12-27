class_name AudioScene
extends RefCounted
## The sound around the fight (docs/audio/friends-sound.md): one quiet wind bed and the buildings. Reads the sim's state and
## events, never writes them, and draws nothing from the sim's RNG. Created and called by AudioCues; numbers and switches in
## data/scene_cues.json (the menu sounds there are played by AudioVoices.ui, not from here).
##
## The wind is one looped voice: started low, faded to its level, then moved a few times a second: louder high above the
## ground, quieter while blows are landing. It stands down when the biome beds are on (data/world_cues.json). It is kept fed
## (AudioCues.LOOP_KEEP_TICKS): when the game is held or left, no ticks run, nothing feeds it and it fades out
## (AudioCues.LOOP_TTL_MS); it comes back where it was when the ticks do.
##
## Buildings: building_hit and floor_hit (a blow into one), building_stage (windows out; a part gone or a shell),
## floors_fall (a stack coming down) and building_fall (a collapse; a blast's ripple carries its own delay). An area blast
## can send a score of these in one tick, so each kind makes at most one cue a tick (the one nearest the fighters), louder
## for more of them, with a short wait before the next.
##
## A roof send (a felled pack body down through a house; AudioHorde.roof_entry) has its own crash and settling in place of that
## house's hit and crack.

const PATH := "res://audio/data/scene_cues.json"
const GROUP := "wind"
const KINDS: Array = ["hit", "glass", "crack", "floors", "fall"]
const SENT_TICKS := 4        # a send is over the tick it stops on a roof: it still counts for this long

var cfg: Dictionary = {}
var cues                                    # AudioCues

var _wind_on: bool = false                  # the loop has been asked for in this match
var _duck: float = 0.0                      # 0..1+: how much the fight is holding the wind down
var _duck_tick: int = 0
var _next_upd: int = 0
var _fed_tick: int = 0                      # the last tick the wind was told anything
var _next_ok: Dictionary = {}               # kind -> the tick it may sound again
var _due: Array = []                        # {tick, cue}: a collapse that comes after its blast's ripple
var _roof: Dictionary = {}                  # fighter slot -> {y, tick, v: the downward speeds of the last ticks, sent (the tick up to which it still counts as sent), next}: a sent body coming down on a roof
var _met: Dictionary = {}                   # "actor.building" -> {tick, big}: the last building_hit of that body on that building (again_ticks); big: a crash through or an embed was among them
var _rubble_wait: Array = []                # big slab landings the host has told since the last tick (rubble_land)
var _flights: Dictionary = {}               # mover slot -> {n, tick}: the body hits of its flight so far (body_hit)
var _struck: Dictionary = {}                # struck slot -> true: this tick's body hits that are heard


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)


func reset() -> void:
	_wind_on = false
	_duck = 0.0
	_duck_tick = 0
	_next_upd = 0
	_fed_tick = 0
	_next_ok.clear()
	_due.clear()
	_roof.clear()
	_rubble_wait.clear()
	_met.clear()
	_flights.clear()
	_struck.clear()


func wind_enabled() -> bool:
	return bool(cfg.get("wind", {}).get("enabled", false)) and not (cues.world != null and cues.world.enabled())


func buildings_enabled() -> bool:
	return bool(cfg.get("buildings", {}).get("enabled", false))


## Before the tick is read: whose landing damage a body hit will answer for, and the flight counts moved with a pack body that changes slot (cue horde_carry).
func begin(events: Array) -> void:
	_struck.clear()
	var R: Dictionary = cfg.get("body_hit", {})
	if R.is_empty() or not bool(R.get("enabled", false)):
		return
	for e in events:
		if String(e.type) == "cue" and String(e.kind) == "horde_carry":
			AudioHorde.swap_slots(_flights, int(e.actor), int(String(e.text)))
		elif String(e.type) == "body_hit" and float(e.amount) >= float(R.silent_below):
			_struck[int(e.target)] = true


## Whether a damage event is a body hit's own: the struck body's landing-kind damage on the tick of the hit. Its sound is the thud, not a fist's.
func covers(e) -> bool:
	return String(e.kind) == "impact" and _struck.has(int(e.victim))


## One tick: its events (S.out.fx), the cues appended to out.
func consume(S: SimState, events: Array, out: Array) -> void:
	if buildings_enabled():
		_buildings(S, events, out)
		_roofs(S, out)
	_wall_meets(S, events, out)
	_body_hits(S, events, out)
	_rubble(S, out)
	if wind_enabled():
		_wind(S, events, out)


# ---- the wind

func _wind(S: SimState, events: Array, out: Array) -> void:
	var W: Dictionary = cfg.wind
	var dt: int = maxi(S.tick - _duck_tick, 0)
	_duck_tick = S.tick
	if dt > 0 and _duck > 0.0:
		_duck *= exp(-float(dt) / (float(W.duck_decay_s) * 60.0))
	for e in events:
		if String(e.type) == "damage":
			_duck += float(e.amount) * float(W.duck_per_damage)
	if not _wind_on:
		_wind_on = true
		_next_upd = S.tick + int(W.update_every)
		var start = _level(S, 0)
		var target: float = start.gain_db
		start.gain_db = float(W.start_db)
		out.append(start)
		var up = _level(S, int(W.fade_ms))
		up.gain_db = target
		up.update = true
		out.append(up)
		_next_upd = S.tick + int(ceil(float(W.fade_ms) * 0.06))     # let the fade finish before the first move
		_fed_tick = S.tick
		return
	# An update goes on every beat, moved or not: if the loop had to wait for its sound to be rendered, the next one sets its level.
	if S.tick >= _next_upd:
		_next_upd = S.tick + int(W.update_every)
		var u = _level(S, int(W.ramp_ms))
		u.update = true
		out.append(u)
		_fed_tick = S.tick
	elif S.tick - _fed_tick >= AudioCues.LOOP_KEEP_TICKS:
		var k = _level(S, int(W.ramp_ms))
		k.update = true
		k.feed = true
		out.append(k)
		_fed_tick = S.tick


func _level(S: SimState, ramp_ms: int):
	var W: Dictionary = cfg.wind
	var p: Vector2 = _pair(S)
	var alt: float = clampf((p.y - WorldTerrain.groundY(S, p.x)) / float(W.alt_ref), 0.0, 1.0)
	var c = cues.Cue.new()
	c.sound = String(W.sound)
	c.gain_db = float(W.gain_db) + float(W.alt_db) * alt + float(W.duck_db) * clampf(_duck, 0.0, 1.0)
	c.x = p.x
	c.y = p.y
	c.bus = String(W.bus)
	c.priority = int(W.priority)
	c.cls = "amb.wind"
	c.cap = 1
	c.group = GROUP
	c.ambient = true
	c.loop = true
	c.ttl_ms = AudioCues.LOOP_TTL_MS
	c.ramp_ms = ramp_ms
	return c


## The middle of the fight's bodies, from the list: each one's shortest arc from the first, averaged, and their mean height.
func _pair(S: SimState) -> Vector2:
	var from_x: float = 0.0
	var dx: float = 0.0
	var y: float = 0.0
	var n: int = 0
	for f in S.fighters:
		if n == 0:
			from_x = f.x
		dx += SimWrap.sdx(from_x, f.x)
		y += f.y
		n += 1
	var k: float = float(maxi(n, 1))
	return Vector2(SimWrap.wrap(from_x + dx / k), y / k)


# ---- a sent body meets a building (Game Design rulings-2026-12-19 section 2; Simulation's SimMeet, behind data/fight/meet.json; docs/audio/building-impact-plan.md)
# One building_hit for each meeting, its `cls` the building's strength class (0 a house .. 2 a tall tower; -1 is the older hit, which is the loop's below). The old
# sounds for what the building does (glass, cracks, floors, the fall) come from its own events as before; these are the body's: how big the blow was on how big a building.

## The meetings of this tick: at most one of each outcome a body (the strongest), so a run through a street is a crash a building and never a chatter.
func _meetings(S: SimState, events: Array, out: Array) -> void:
	var M: Dictionary = cfg.get("body", {})
	if M.is_empty() or not bool(M.get("enabled", false)):
		return
	var best: Dictionary = {}
	for e in events:
		if String(e.type) != "building_hit" or int(e.cls) < 0 or not M.outcomes.has(String(e.text)):
			continue
		if not _fresh(S, e, int(M.again_ticks)):
			continue
		var key: String = "%d.%s" % [int(e.actor), String(e.text)]
		if not best.has(key) or float(e.spd) > float(best[key].spd):
			best[key] = e
	var keys: Array = best.keys()
	keys.sort_custom(func(a, b): return float(best[a].spd) > float(best[b].spd) if float(best[a].spd) != float(best[b].spd) else String(a) < String(b))
	for key in keys.slice(0, int(M.max_per_tick)):
		_meeting(S, best[key], M, out)


## One sound a contact: a body scraping down a wall sends building_hit on nearly every tick, so the same body on the same building is heard once, until it
## has let go for `again` ticks. A crash through or an embed is still heard after lighter ones only (the wall gave way).
func _fresh(S: SimState, e, again: int) -> bool:
	var key: String = "%d.%d" % [int(e.actor), int(e.b)]
	var big: bool = String(e.text) in ["through", "embed"]
	var last = _met.get(key)
	var held: bool = last != null and S.tick >= int(last.tick) and S.tick - int(last.tick) <= again      # (a replay that steps back starts over)
	_met[key] = {"tick": S.tick, "big": big or (held and bool(last.big))}
	return not held or (big and not bool(last.big))


func _meeting(S: SimState, e, M: Dictionary, out: Array) -> void:
	var how: String = String(e.text)
	var O: Dictionary = M.outcomes[how]
	var cls: int = clampi(int(e.cls), 0, 2)
	var C: Dictionary = M.classes[cls]
	var speed: float = float(e.spd) if how == "through" else float(e.k)      # a crash by the whole speed it came with; the rest by what went into the face
	var by_speed: float = clampf(float(M.db_per_doubling) * log(maxf(speed, 1.0) / float(M.ref_speed)) / log(2.0), float(M.speed_db_min), float(M.speed_db_max))
	var base: float = float(C.db) + by_speed + float(O.get("db", 0.0)) + (float(M.pack_db) if _pack(S, int(e.actor)) else 0.0)
	var pitch: float = float(C.pitch) * clampf(1.0 + float(M.pitch_per_doubling) * log(maxf(speed, 1.0) / float(M.ref_speed)) / log(2.0), float(M.pitch_min), float(M.pitch_max))
	var B: Dictionary = cfg.buildings
	for L in O.layers:
		if bool(L.get("first_of_run", false)) and int(e.n) > 1:
			continue      # one rush under a whole run, at its first building
		var R: Dictionary = M.sounds[String(L.id)]
		var c = cues.make_cue(String(R.sound), float(e.x), float(e.y), base + float(L.get("db", 0.0)), pitch * float(L.get("pitch", 1.0)) * float(R.get("pitch", 1.0)), int(R.priority), "Sfx", String(R.cls), int(R.cap), String(R.get("caption", "")), S)
		if float(L.get("after_dur", 0.0)) > 0.0:
			if float(e.dur) <= 0.0:
				continue
			_due.append({"tick": S.tick + int(round(float(e.dur) * 60.0)), "cue": c})
		else:
			out.append(c)
	if O.has("material_db"):
		out.append(_material(S, M, String(C.material), float(e.x), float(e.y), base + float(O.material_db), pitch))


## What the building is made of, under the blow: the sim has no material, so it is the class's (a house timber and tile, a low tower concrete, a tall one steel).
func _material(S: SimState, M: Dictionary, material: String, x: float, y: float, gain_db: float, pitch: float):
	var R: Dictionary = M.materials[material]
	return cues.make_cue(String(R.sound), x, y, gain_db + float(R.get("db", 0.0)), pitch * float(R.get("pitch", 1.0)), int(R.priority), "Sfx", String(R.cls), int(R.cap), "", S)


func _pack(S: SimState, actor: int) -> bool:
	return actor >= 0 and actor < S.fighters.size() and SimMeet.isPack(S.fighters[actor])


## A flight or a dash that meets a wall turns up it (Simulation's event wall_meet: x, y, amount the speed it came with; docs/audio/friends-sound.md):
## one soft thud, by the speed, under body.turn. A walk into a wall stops and says nothing, and anything slower than silent_below is silent too.
func _wall_meets(S: SimState, events: Array, out: Array) -> void:
	var M: Dictionary = cfg.get("body", {})
	var R: Dictionary = M.get("turn", {})
	if R.is_empty() or not bool(M.get("enabled", false)) or not bool(R.get("enabled", false)):
		return
	var met: Array = events.filter(func(e): return String(e.type) == "wall_meet" and float(e.amount) >= float(R.silent_below))
	met.sort_custom(func(a, b): return float(a.amount) > float(b.amount) if float(a.amount) != float(b.amount) else int(a.actor) < int(b.actor))
	for e in met.slice(0, int(M.max_per_tick)):
		var doublings: float = log(float(e.amount) / float(M.ref_speed)) / log(2.0)
		var db: float = float(R.db) + clampf(float(M.db_per_doubling) * doublings, float(M.speed_db_min), float(M.speed_db_max)) + (float(M.pack_db) if _pack(S, int(e.actor)) else 0.0)
		var pitch: float = float(R.pitch) * clampf(1.0 + float(M.pitch_per_doubling) * doublings, float(M.pitch_min), float(M.pitch_max))
		out.append(cues.make_cue(String(R.sound), float(e.x), float(e.y), db, pitch, int(R.priority), "Sfx", String(R.cls), int(R.cap), "", S))


# ---- a sent body hits another body (Simulation's event body_hit; docs/audio/body-hit.md)

func _body_hits(S: SimState, events: Array, out: Array) -> void:
	var R: Dictionary = cfg.get("body_hit", {})
	if R.is_empty() or not bool(R.get("enabled", false)):
		return
	var hits: Array = []
	for e in events:
		if String(e.type) != "body_hit" or float(e.amount) < float(R.silent_below):
			continue
		var mover: int = int(e.actor)
		var t = _flights.get(mover)
		var n: int = 0
		if t != null and S.tick >= int(t.tick) and S.tick - int(t.tick) <= int(R.flight_ticks):      # (a replay that steps back starts over)
			n = int(t.n)
		_flights[mover] = {"n": n + 1, "tick": S.tick}
		_flights[int(e.target)] = {"n": n + 1, "tick": S.tick}      # a chain is later in the same flight
		hits.append({"e": e, "n": n, "at": hits.size()})
	hits.sort_custom(func(a, b): return float(a.e.amount) > float(b.e.amount) if float(a.e.amount) != float(b.e.amount) else int(a.at) < int(b.at))
	for h in hits.slice(0, int(R.max_per_tick)):
		var e = h.e
		var doublings: float = log(maxf(float(e.amount), 1.0) / float(R.ref_speed)) / log(2.0)
		var later: int = int(h.n)
		var db: float = float(R.db) + clampf(float(R.db_per_doubling) * doublings, float(R.speed_db_min), float(R.speed_db_max)) + maxf(float(R.later_db) * later, float(R.later_db_min))
		var pitch: float = clampf(1.0 + float(R.pitch_per_doubling) * doublings, float(R.pitch_min), float(R.pitch_max)) * pow(float(R.later_pitch), mini(later, 3))
		out.append(cues.make_cue(String(R.sound), float(e.x), float(e.y), db, pitch, int(R.priority), "Sfx", String(R.cls), int(R.cap), "", S))


# ---- a sent body comes down on a roof

## No event says so (a send that reaches a roof just stops on it; a juggled or a flying body lands), so it is read from the bodies: one that was
## sent (launched, juggled, knocked down, or on a send's rush), coming down at min_speed or more in the last three ticks, now stopped with a roof
## under its feet. Pack bodies are left to the horde's own landing sounds. Reads only.
func _roofs(S: SimState, out: Array) -> void:
	var M: Dictionary = cfg.get("body", {})
	if M.is_empty() or not bool(M.get("enabled", false)) or not bool(M.roof.enabled):
		return
	var R: Dictionary = M.roof
	for i in range(S.fighters.size()):
		var f = S.fighters[i]
		if SimMeet.isPack(f):
			continue
		var sent: bool = f.state == "launched" or f.state == "juggled" or f.state == "down" or (f.rush != null and f.rush.tgt == null and f.rush.loop == 0)
		if not _roof.has(i) or S.tick < int(_roof[i].tick):
			_roof[i] = {"y": f.y, "tick": S.tick, "v": [0.0, 0.0, 0.0], "sent": S.tick + SENT_TICKS if sent else -1, "next": 0}
			continue
		var t: Dictionary = _roof[i]
		var dt: int = S.tick - int(t.tick)
		if dt == 0:
			continue      # a frozen tick (a hit-stop): nothing moved
		var down: float = (float(t.y) - f.y) * 60.0 / float(dt)
		var v: Array = t.v
		var fast: float = maxf(v[0], maxf(v[1], v[2]))
		if sent:
			t.sent = S.tick + SENT_TICKS
		if down < float(R.stopped_below) and fast >= float(R.min_speed) and S.tick <= int(t.sent) and S.tick >= int(t.next):
			var st: Dictionary = WorldStructures.standingAt(S, f.x, f.y, f.z, 0.0, float(R.above))
			if String(st.kind) == "roof" and absf(f.y - float(st.y)) <= float(R.above):
				t.next = S.tick + int(R.cooldown_ticks)
				_roof_hit(S, M, R, S.buildings[int(st.b)], f.x, f.y, fast, out)
			v[0] = 0.0
			v[1] = 0.0
			v[2] = 0.0
		v.pop_front()
		v.append(maxf(down, 0.0))
		t.y = f.y
		t.tick = S.tick


func _roof_hit(S: SimState, M: Dictionary, R: Dictionary, b, x: float, y: float, speed: float, out: Array) -> void:
	var C: Dictionary = M.classes[clampi(WorldBrunt.strengthClass(b), 0, 2)]
	var octaves: float = log(maxf(speed, 1.0) / float(R.ref_speed)) / log(2.0)
	var gain: float = float(R.db) + clampf(float(M.db_per_doubling) * octaves, float(M.speed_db_min), float(M.speed_db_max))
	var pitch: float = float(C.pitch) * clampf(1.0 + float(M.pitch_per_doubling) * octaves, float(M.pitch_min), float(M.pitch_max))
	var T: Dictionary = M.sounds[String(R.thud)]
	out.append(cues.make_cue(String(T.sound), x, y, gain, pitch * float(R.thud_pitch), int(R.priority), "Sfx", String(R.cls), int(R.cap), String(R.caption), S))
	out.append(_material(S, M, String(C.material), x, y, gain + float(R.material_db), pitch))


# ---- big slabs landing (VFX's rubble_land; docs/audio/building-impact-plan.md)

## The host tells a landing the picture shows (presentation only: nothing of it is in the sim). size 0 to 2, material "concrete", "steel",
## "timber" or "glass", weight 0 to 1. It sounds on the next tick, at most max_per_tick of them, the heaviest first; the rest are dropped.
func rubble_land(size: int, material: String, weight: float, x: float, y: float) -> void:
	if not bool(cfg.get("rubble", {}).get("enabled", false)) or _rubble_wait.size() >= 64:
		return
	_rubble_wait.append({"size": clampi(size, 0, 2), "material": material, "weight": clampf(weight, 0.0, 1.0), "x": x, "y": y, "n": _rubble_wait.size()})


func _rubble(S: SimState, out: Array) -> void:
	if _rubble_wait.is_empty():
		return
	var R: Dictionary = cfg.rubble
	_rubble_wait.sort_custom(func(a, b): return int(a.size) > int(b.size) or (int(a.size) == int(b.size) and (float(a.weight) > float(b.weight) or (float(a.weight) == float(b.weight) and int(a.n) < int(b.n)))))
	for s in _rubble_wait.slice(0, int(R.max_per_tick)):
		var Z: Dictionary = R.sizes[int(s.size)]
		var m: Dictionary = R.materials.get(String(s.material), R.materials.concrete)
		var gain: float = float(R.db) + float(Z.db) + float(m.get("db", 0.0)) + float(R.weight_db) * (float(s.weight) - 0.5) * 2.0
		out.append(cues.make_cue(String(m.sound), float(s.x), float(s.y), gain, float(Z.pitch) * float(m.get("pitch", 1.0)), int(R.priority), "Sfx", String(R.cls), int(R.cap), String(R.get("caption", "")), S))
	_rubble_wait.clear()


# ---- the buildings

func _buildings(S: SimState, events: Array, out: Array) -> void:
	if not _due.is_empty():
		var keep: Array = []
		for d in _due:
			if S.tick >= int(d.tick):
				out.append(d.cue)
			else:
				keep.append(d)
		_due = keep
	var seen: Dictionary = {}               # kind -> {n, x, y, h, db, delay, far}
	var roofed: Dictionary = {}             # building index -> holed: the houses a roof send entered this tick (their stage events come first in the list)
	for e in events:
		if String(e.type) == "building_hit" and int(e.cls) < 0 and cues.horde.roof_entry(S, e):
			roofed[int(e.b)] = cues.horde.roof_crash(S, e, out)
	_meetings(S, events, out)
	for e in events:
		match String(e.type):
			"building_hit":
				if int(e.cls) >= 0:
					continue      # a sent body's meeting (SimMeet): _meetings sounds it
				if roofed.is_empty() or not roofed.has(int(e.b)):
					_note(S, seen, "hit", float(e.x), float(e.y), float(e.h), _outcome_db(String(e.outcome)), 0.0, 1.0)
			"floor_hit":
				_note(S, seen, "hit", float(e.x), float(e.y), 0.0, _outcome_db(String(e.outcome)), 0.0, 1.0)
			"building_stage":
				var to: int = int(e.to)
				if to == 1:
					_note(S, seen, "glass", float(e.x), float(e.y) + float(e.h) * 0.5, float(e.h), 0.0, 0.0, 1.0)
				elif (to == 2 or to == 3) and (roofed.is_empty() or not roofed.get(int(e.b), false)):
					_note(S, seen, "crack", float(e.x), float(e.y) + float(e.h) * 0.5, float(e.h), 0.0, 0.0, 1.0)
			"floors_fall":
				_note(S, seen, "floors", float(e.x), WorldTerrain.groundY(S, float(e.x)), 0.0, 0.0, 0.0, 1.0)
			"building_fall":
				# depth carries the building's height (SimFx.buildingFall); n folds in the implodes past the event cap
				_note(S, seen, "fall", float(e.x), WorldTerrain.groundY(S, float(e.x)), float(e.depth), 0.0, float(e.delay), maxf(float(e.n), 1.0))
	if seen.is_empty():
		return
	var B: Dictionary = cfg.buildings
	for kind in KINDS:
		if not seen.has(kind) or S.tick < int(_next_ok.get(kind, 0)):
			continue
		var s: Dictionary = seen[kind]
		var R: Dictionary = B[kind]
		_next_ok[kind] = S.tick + int(R.cooldown_ticks)
		var gain: float = float(R.gain_db) + float(s.db) + minf(float(B.gain_db_per_ln) * log(float(s.n)), float(B.count_db_max))
		var pitch: float = 1.0
		if float(s.h) > 0.0:
			pitch = clampf(pow(float(s.h) / float(B.ref_height), float(B.pitch_exp)), float(B.pitch_min), float(B.pitch_max))
		var c = cues.make_cue(String(R.sound), float(s.x), float(s.y), gain, pitch, int(R.priority), "Sfx", String(R.cls), int(R.cap), String(R.get("caption", "")), S)
		if float(s.delay) > 0.0:
			_due.append({"tick": S.tick + int(round(float(s.delay) * 60.0)), "cue": c})
		else:
			out.append(c)


## Gather one event of a kind: count them, and keep the one nearest the fighters (the loudest outcome's trim with it).
func _note(S: SimState, seen: Dictionary, kind: String, x: float, y: float, h: float, db: float, delay: float, n: float) -> void:
	var far: float = absf(SimWrap.sdx(_pair(S).x, x))
	if not seen.has(kind):
		seen[kind] = {"n": n, "x": x, "y": y, "h": h, "db": db, "delay": delay, "far": far}
		return
	var s: Dictionary = seen[kind]
	s.n = float(s.n) + n
	s.db = maxf(float(s.db), db)
	if far < float(s.far):
		s.x = x
		s.y = y
		s.h = h
		s.delay = delay
		s.far = far


func _outcome_db(outcome: String) -> float:
	return float(cfg.buildings.hit.ratio_db.get(outcome, 0.0))
