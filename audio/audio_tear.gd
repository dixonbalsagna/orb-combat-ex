class_name AudioTear
extends RefCounted
## The long tear of a skid that opens a trench (docs/audio/ground-breaks.md §9), on VFX's one step list
## (render/vfx/skid_steps.gd, VfxSkidSteps): a low loop under the body that follows its speed, a sound on a step for what stands
## there (Step.stands: a slab's crack with its thud 5 ticks into the same recipe, a faint pat for a sod, a tick for an ice plate,
## nothing for "none"), the heap where the body stops, and the ground settling after it. A step sounds on the tick the list gives it.
## A rolling body raises no steps: at each strike VFX's rule finds (VfxPlough.RollStrikes; the match sends no event) it thuds and
## tears a small piece, and the scrape sits lower between them. A hop off a bump is the same skid: the bed stops while the
## body is in the air and the step count goes on where it was, as in the picture. Presentation only: reads the fighters, never writes them.
## Off by `enabled` in data/tear_cues.json, and off while the step list is not in the build (it lands with VFX's skid-slabs park), so
## the list is loaded by path and not by class name.
##
## A SLIDE ON THE FEET has its own, smaller sound behind its own switch (data `feet`, off): the heels bite, a scrape follows the speed,
## torn earth or slab comes up every so often along the way, and a fast one ends in a low thud. It covers the long skid on the feet
## (`slideFeet`) and the short knock back along the ground that the director carries (event knockback, slideShort or bump), for any body.
## It needs neither the step list nor the trench. VFX's feet earth (docs/vfx/feet-slide.md) reads the same two things.

const PATH := "res://audio/data/tear_cues.json"
const STEPS := "res://render/vfx/skid_steps.gd"
const PLOUGH := "res://render/vfx/plough.gd"
const DRAWN_WITHOUT := 4         # the slots VFX stands slabs for without its every-slot count (skid.gd's tracks)
const TOUCHES := ["land", "bounce", "shake", "crater", "building_hit", "interior_contact"]      # the events a real contact comes with

var cues
var cfg: Dictionary = {}
var _steps = null
var _plough = null              # VFX's plough script where it says which slots it serves (VfxPlough.slots)
var _rolls = null               # my own VfxPlough.RollStrikes, where the script has it
var _tracks: Dictionary = {}     # fighter slot -> the skid being heard
var _missed: Dictionary = {}     # fighter slot -> true: a skid with no place among them (refused, or given up to a player's)
var _feet: Dictionary = {}       # fighter slot -> the slide on the feet being heard
var _knocks: Dictionary = {}     # fighter slot -> {until, rush, x}: a short knock back the director is carrying
var _due: Array = []             # {tick, cue}: the last pieces, after the heap
var _touches: Array = []         # where this tick something struck the ground or a body: the wear reported there is not mere friction


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)
	if ResourceLoader.exists(STEPS):
		_steps = load(STEPS)
	if ResourceLoader.exists(PLOUGH):
		var P: Script = load(PLOUGH)
		if P.get_script_method_list().any(func(m): return String(m.name) == "slots"):
			_plough = P
			_new_rolls()


func enabled() -> bool:
	return _steps != null and bool(cfg.get("enabled", false))


func feet_on() -> bool:
	return bool(cfg.get("feet", {}).get("enabled", false))


func reset() -> void:
	_tracks.clear()
	_missed.clear()
	_feet.clear()
	_knocks.clear()
	_due.clear()
	_new_rolls()


func _new_rolls() -> void:
	if _plough != null and _plough.get_script_constant_map().has("RollStrikes"):
		_rolls = _plough.get_script_constant_map()["RollStrikes"].new()


# the strikes of this tick: [{slot, x, force, ...}]
func strikes(S: SimState) -> Array:
	return _rolls.step(S) if _rolls != null else []


## True while a tear is being heard near x: the ordinary slide sound stands down there (AudioWorld).
func covers(x: float) -> bool:
	for d in [_tracks, _feet]:
		for k in d:
			if absf(SimWrap.sdx(float(d[k].x), x)) <= float(cfg.covers_within):
				return true
	return false


## Before the tick's events are read.
func begin(events: Array) -> void:
	_touches = events.filter(func(e): return TOUCHES.has(String(e.type))).map(func(e): return float(e.x))


## True for the slide's own friction wear on a body the tear is following (sim/world/slide.gd: along the way and as it stops):
## nothing strikes the body and the tear is that sound, so it makes no hit and does not duck the bed. A blow (it shows a number)
## is not wear; nor is what a landing, a bounce, a wall or a rim takes (they land, shake or dig on the same tick).
func wear(S: SimState, e) -> bool:
	if String(e.type) != "damage" or e.get("number") != false or String(e.kind) != "impact":      # an event that says nothing of a number is a blow
		return false
	var i: int = int(e.victim)
	var feet: bool = _feet.has(i)      # only ever with the feet's switch on
	if not feet and not (enabled() and (_tracks.has(i) or _missed.has(i))):      # a skid with no place is still no blow
		return false
	var f = S.fighters[i]
	if f.state != "down" and (f.slide <= 0.0 or f.slideFeet != feet):
		return false
	return not _touches.any(func(x): return absf(SimWrap.sdx(x, f.x)) <= float(cfg.covers_within))


## One tick: the cues appended to out. Call it after the fight's own cues are in out (a hit or a line ducks the bed) and before
## AudioWorld (which asks `covers`).
func consume(S: SimState, events: Array, out: Array) -> void:
	if feet_on():
		_feet_consume(S, events, out)
	if not enabled():
		return
	var hit: bool = events.any(func(e): return String(e.type) == "damage" and not wear(S, e)) or out.any(func(c): return c.kind == "voice")
	var frozen: bool = events.any(func(e): return String(e.type) == "tick" and bool(e.frozen))
	for i in _order(S):
		var f = S.fighters[i]
		var sliding: bool = f.slide > 0.0 and not f.slideFeet
		if _tracks.has(i):
			var T: Dictionary = _tracks[i]
			if not frozen:
				T.n = int(T.n) + 1      # every tick that runs, in the air too, as the picture counts them
			if absf(SimWrap.sdx(float(T.x0), f.slideX0)) > 1.0 or f.slideD < float(T.d) - 1.0:
				_stop(S, i, f, out)      # another journey
			elif not sliding:
				if not f.slideFeet and f.state == "launched" and not events.any(func(e): return String(e.type) == "journey_end" and int(e.actor) == i):
					_lift(i, out)      # off a bump or an edge: the same skid, if it comes down sliding
					continue
				_stop(S, i, f, out)
		if not sliding:
			if f.state != "launched":      # (in the air off a bump it is the same skid)
				_missed.erase(i)
			continue
		if not _tracks.has(i):
			if not _room(S, f, out):
				_missed[i] = true
				continue
			_tracks[i] = _start(S, f)
			if _missed.erase(i):
				_catch_up(S, f, _tracks[i])
		_follow(S, i, f, hit, out)
	for s in strikes(S):      # asked every tick: the rule counts the body's turns
		if _tracks.has(int(s.slot)):      # the two places, players first, as for the scrape
			_strike(S, s, out)
	for k in range(_due.size() - 1, -1, -1):
		if S.tick >= int(_due[k].tick):
			out.append(_due[k].cue)
			_due.remove_at(k)


func _look(S: SimState, x: float) -> String:
	return String(WorldContact.lookAt(S, x))


# which bed, heap and settling a look takes (data `looks`)
func _family(look: String) -> String:
	return String(cfg.looks.get(look, "soil"))


# the tier the picture hands the list: the sliding body's own launch tier, whole, and never under 1
static func tier_of(f) -> int:
	return maxi(int(floor(f.launchTier + 0.001)), 1)


# the same start as VfxSkid.step, so the picture and the sound walk the same list
func _start(S: SimState, f) -> Dictionary:
	var tr = _steps.new()
	tr.begin(f.slideX0, _look(S, f.x), tier_of(f))
	var way: float = SimWrap.sdx(f.slideX0, f.x)
	var dir: float = signf(f.vx) if absf(f.vx) > 1.0 else (signf(way) if absf(way) > 1.0 else 1.0)
	return {"tr": tr, "x0": float(f.slideX0), "dir": dir, "fam": "", "stood": "none", "d": -1.0, "n": 0, "air": false, "made": 0, "x": float(f.x), "bed": "", "group": "", "upd": 0, "duck_to": 0}


func _follow(S: SimState, slot: int, f, hit: bool, out: Array) -> void:
	var T: Dictionary = _tracks[slot]
	T.x = float(f.x)
	if hit:
		T.duck_to = S.tick + int(cfg.bed.duck_ticks)
	if f.slideD <= float(T.d):
		return      # a held frame: the body has not moved
	T.d = float(f.slideD)
	T.air = false
	var u: float = absf(f.vx) / float(cfg.speed.full)
	var look: String = _look(S, f.x)
	var fam: String = _family(look)
	T.fam = fam
	var F: Dictionary = cfg.families[fam]
	# a rolling body leaves only the thin furrow: no steps, as in the picture; the bed goes on
	var steps: Array = T.tr.advance(f.slideD, float(T.dir), absf(f.vx), int(T.n), look) if f.tumbleT < 0 else []
	for st in steps:
		T.made = int(T.made) + 1
		T.stood = String(st.stands)
		if slot >= drawn_slots(S) or not cfg.stands.has(st.stands):
			continue      # nothing stands here, so nothing is heard: the bed carries the scrape
		var K: Dictionary = cfg.stands[st.stands]
		var P: Dictionary = cfg.piece
		var pitches: Array = F.pitches
		var pitch: float = float(pitches[int(st.k) % pitches.size()]) * (float(P.pitch_fast) + float(P.pitch_slow_add) * (1.0 - minf(float(st.u), 1.0)))
		var db: float = float(F.piece_db) + float(K.db) + float(P.db_per_log) * log(clampf(float(st.u), float(P.u_min), float(P.u_max))) / log(10.0)
		if float(st.u) < float(F.thin_u):
			db += float(P.thin_db)
		out.append(_piece_cue(S, _piece(K, F), float(st.x), db, pitch))
	_bed(S, slot, f, u, F, out)


func _bed(S: SimState, slot: int, f, u: float, F: Dictionary, out: Array) -> void:
	var T: Dictionary = _tracks[slot]
	var B: Dictionary = cfg.bed
	var id: String = String(F.bed)
	var db: float = float(F.bed_db) + float(B.db_per_log) * log(clampf(u, float(B.u_min), float(B.u_max))) / log(10.0)
	if S.tick < int(T.duck_to):
		db += float(B.duck_db)
	if f.tumbleT >= 0:
		db += float(cfg.roll.bed_db)
	# the last stretch is only a thin furrow (4 body heights on rock, 3 on soil, by the speed share that leaves): thin out before the heap
	db += float(B.thin_db) * clampf((float(F.thin_u) - u) / maxf(float(F.thin_u) - float(B.thin_floor), 0.01), 0.0, 1.0)
	var pitch: float = float(B.pitch_base) + float(B.pitch_per_u) * minf(u, float(B.pitch_u_max))
	if String(T.bed) != "" and String(T.bed) != id:
		_stop_group(out, String(T.group), int(B.cross_ms))      # the ground changed: the old bed goes out under the new one
		T.bed = ""
	if String(T.bed) == "":
		if u < float(B.start_u) and int(T.made) == 0 and not cues.horde.sent_body(slot):
			return      # a slow bump: nothing until it has covered a step (a body an aimed finish sent along the ground is heard at once, however slow)
		T.bed = id
		T.group = "tear.%d.%s" % [slot, id]
		var start = _cue(S, id, f.x, float(B.start_db), pitch, B)
		start.group = T.group
		start.loop = true
		start.ttl_ms = int(B.ttl_ms)
		out.append(start)
		T.upd = S.tick
	if S.tick >= int(T.upd):
		T.upd = S.tick + int(B.update_every)
		var up = _cue(S, id, f.x, db, pitch, B)
		up.group = T.group
		up.update = true
		up.ramp_ms = int(B.ramp_ms)
		up.ttl_ms = int(B.ttl_ms)
		out.append(up)


# one strike of a rolling body: the thud, and the piece of ground it tears (the feet's pieces; none on sand, snow or water)
func _strike(S: SimState, s, out: Array) -> void:
	var R: Dictionary = cfg.roll
	var look: String = _look(S, s.x)
	if look == "water":
		return
	var fam: String = _family(look)
	var F: Dictionary = cfg.families[fam]
	var G: Dictionary = cfg.feet.ground[fam]
	var by_force: float = float(R.force_db) * (clampf(float(s.force), 0.0, 1.0) - 1.0)
	if String(F.heap) != "":
		out.append(_cue(S, String(F.heap), float(s.x), float(F.heap_db) + float(R.thud_db) + by_force, 1.0, R.thud))
	if String(G.piece) != "":
		out.append(_piece_cue(S, String(G.piece), float(s.x), float(G.piece_db) + float(R.piece_db) + by_force, 1.0))


# in the air: the bed goes quiet, and the list and its count are kept
func _lift(slot: int, out: Array) -> void:
	var T: Dictionary = _tracks[slot]
	if String(T.bed) != "":
		_stop_group(out, String(T.group), int(cfg.bed.out_ms))
		T.bed = ""
	T.air = true


func _stop(S: SimState, slot: int, f, out: Array) -> void:
	var T: Dictionary = _tracks[slot]
	_tracks.erase(slot)
	if String(T.bed) != "":
		_stop_group(out, String(T.group), int(cfg.bed.out_ms))
	if int(T.made) == 0 or String(T.fam) == "":
		return      # too short to have torn anything
	if bool(T.air) or f.y - WorldTerrain.groundY(S, f.x) > float(cfg.heap.airborne_above):
		return      # it left over an edge: nothing is shoved up
	var F: Dictionary = cfg.families[String(T.fam)]
	if String(F.heap) != "":
		out.append(_cue(S, String(F.heap), f.x, float(F.heap_db), 1.0, cfg.heap))
	out.append(_cue(S, String(F.after), f.x, float(F.after_db), 1.0, cfg.after))
	var K: Dictionary = cfg.stands.get(String(T.stood), {})
	if String(F.heap) != "" and bool(K.get("last", false)) and slot < drawn_slots(S):
		for L in cfg.last:      # the last pieces, further apart and quieter: only where slabs stood
			_due.append({"tick": S.tick + int(round(float(L[0]) * 60.0)), "cue": _piece_cue(S, _piece(K, F), f.x, float(F.piece_db) + float(K.db) + float(L[1]), float(L[2]))})


# a place among the tears: a player's own skid always gets one, and takes a pack body's when both are taken
func _room(S: SimState, f, out: Array) -> bool:
	if _tracks.size() < int(cfg.max_tears):
		return true
	if not _is_fighter(f):
		return false
	var far: int = _farthest(S, _tracks)
	if far < 0:
		return false
	_give_up(far, out)
	return true


# its bed fades; no heap and no settling, as the body has not stopped
func _give_up(slot: int, out: Array) -> void:
	var T: Dictionary = _tracks[slot]
	_tracks.erase(slot)
	_missed[slot] = true
	if String(T.bed) != "":
		_stop_group(out, String(T.group), int(cfg.bed.out_ms))


# a skid heard late: walk the steps it has already passed without a sound, so they are not all said at once
func _catch_up(S: SimState, f, T: Dictionary) -> void:
	var look: String = _look(S, f.x)
	var tick: int = 0
	while true:
		var steps: Array = T.tr.advance(f.slideD, float(T.dir), absf(f.vx), tick, look)
		if steps.is_empty():
			break
		for st in steps:
			T.made = int(T.made) + 1
			T.stood = String(st.stands)
		tick += 1000      # past the list's least gap between steps
	T.tr.last_tick = -1000000


# ---- a slide on the feet (data `feet`)

func _feet_consume(S: SimState, events: Array, out: Array) -> void:
	var F: Dictionary = cfg.feet
	for e in events:      # the pack's places change hands first: the tick's other events already name the new ones
		if String(e.type) == "cue" and String(e.kind) == "horde_carry":
			AudioHorde.swap_slots(_feet, int(e.actor), int(String(e.text)))
			AudioHorde.swap_slots(_knocks, int(e.actor), int(String(e.text)))
	for e in events:
		if String(e.type) != "knockback" or not ["slideShort", "bump"].has(String(e.kind)):
			continue      # a long one is the sim's skid on the feet, read from the body; drift is in the air
		var i: int = int(e.victim)
		if i < 0 or i >= S.fighters.size() or S.fighters[i].rush == null:
			continue
		var secs: float = float(maxi(int(e.n) - S.tick, 1)) / 60.0
		if float(e.amount) < float(F.min_dist) or float(e.amount) / secs < float(F.min_speed):
			continue
		_knocks[i] = {"until": int(e.n), "rush": float(S.fighters[i].rush.end), "x": float(e.x)}
	var hit: bool = events.any(func(e): return String(e.type) == "damage" and not wear(S, e)) or out.any(func(c): return c.kind == "voice")
	for i in _order(S):
		var f = S.fighters[i]
		var skid: bool = f.slide > 0.0 and f.slideFeet
		var carry: bool = false
		if _knocks.has(i):
			var K: Dictionary = _knocks[i]
			carry = f.rush != null and absf(float(f.rush.end) - float(K.rush)) < 0.001 and S.tick <= int(K.until)
			if not carry:
				_knocks.erase(i)
		if not skid and not carry:
			if _feet.has(i):
				_feet_stop(S, i, f, out)
			continue
		var speed: float = absf(f.vx)
		if not skid:      # a carried body has no speed of its own: how far it moved since the last tick
			speed = absf(SimWrap.sdx(float(_knocks[i].x), f.x)) * 60.0
			_knocks[i].x = float(f.x)
		if speed <= 1.0:
			continue      # a held frame
		var first: bool = not _feet.has(i)
		if first:
			if speed < float(F.min_speed) or not _feet_room(S, f, out):
				continue
			_feet[i] = {"v0": speed, "x": float(f.x), "run": 0.0, "bed": "", "group": "", "upd": 0, "duck_to": 0, "fam": ""}
		_feet_follow(S, i, f, speed, first, hit, out)


# a place for one more: a fighter takes a pack body's, so a crowd never silences a player's own slide
func _feet_room(S: SimState, f, out: Array) -> bool:
	if _feet.size() < int(cfg.feet.max):
		return true
	if not _is_fighter(f):
		return false
	var far: int = _farthest(S, _feet)
	if far < 0:
		return false
	_feet_drop(far, out)
	return true


static func _is_fighter(f) -> bool:
	return f.hd == null or int(f.hd.kind) == 0


func _feet_follow(S: SimState, slot: int, f, speed: float, first: bool, hit: bool, out: Array) -> void:
	var F: Dictionary = cfg.feet
	var T: Dictionary = _feet[slot]
	T.run = float(T.run) + absf(SimWrap.sdx(float(T.x), f.x))
	T.x = float(f.x)
	T.v0 = maxf(float(T.v0), speed)
	if hit:
		T.duck_to = S.tick + int(F.duck_ticks)
	var u: float = clampf(speed / float(F.full_speed), float(F.u_min), float(F.u_max))
	var look: String = _look(S, f.x)
	var fam: String = _family(look)
	T.fam = fam
	var G: Dictionary = F.ground[fam]
	var by_speed: float = log(u) / log(10.0)
	var pitch: float = float(F.pitch_base) + float(F.pitch_per_u) * u
	if first:
		out.append(_feet_cue(S, String(G.bite), f.x, float(G.bite_db) + float(F.piece_db_per_log) * by_speed, pitch, F.piece))
	elif float(T.run) >= float(F.piece_every):
		T.run = 0.0
		if String(G.piece) != "" and look != "water":      # sand, snow and water tear nothing up
			out.append(_feet_cue(S, String(G.piece), f.x, float(G.piece_db) + float(F.piece_db_per_log) * by_speed, pitch, F.piece))
	var id: String = String(G.bed)
	var db: float = float(G.bed_db) + float(F.bed_db_per_log) * by_speed
	if S.tick < int(T.duck_to):
		db += float(F.duck_db)
	if String(T.bed) != "" and String(T.bed) != id:
		_stop_group(out, String(T.group), int(F.cross_ms))
		T.bed = ""
	if String(T.bed) == "":
		T.bed = id
		T.group = "feet.%d.%s" % [slot, id]
		var start = _feet_cue(S, id, f.x, float(F.start_db), pitch, F.bed)
		start.group = T.group
		start.loop = true
		start.ttl_ms = int(F.ttl_ms)
		out.append(start)
		T.upd = S.tick
	if S.tick >= int(T.upd):
		T.upd = S.tick + int(F.update_every)
		var up = _feet_cue(S, id, f.x, db, pitch, F.bed)
		up.group = T.group
		up.update = true
		up.ramp_ms = int(F.ramp_ms)
		up.ttl_ms = int(F.ttl_ms)
		out.append(up)


func _feet_drop(slot: int, out: Array) -> void:
	var T: Dictionary = _feet[slot]
	_feet.erase(slot)
	if String(T.bed) != "":
		_stop_group(out, String(T.group), int(cfg.feet.out_ms))


func _feet_stop(S: SimState, slot: int, f, out: Array) -> void:
	var F: Dictionary = cfg.feet
	var T: Dictionary = _feet[slot]
	_feet_drop(slot, out)
	var u: float = minf(float(T.v0) / float(F.full_speed), float(F.u_max))
	if u < float(F.heap_min_u) or String(T.fam) == "":
		return
	# no thud where it did not stop: thrown into a lying slide, off an edge or into the air
	if f.slide > 0.0 or f.state == "launched" or f.y - WorldTerrain.groundY(S, f.x) > float(cfg.heap.airborne_above):
		return
	var G: Dictionary = F.ground[String(T.fam)]
	if String(G.heap) != "":
		out.append(_feet_cue(S, String(G.heap), f.x, float(G.heap_db) + float(F.bed_db_per_log) * log(u) / log(10.0), 1.0, F.heap))


func _feet_cue(S: SimState, sound: String, x: float, gain_db: float, pitch: float, meta: Dictionary):
	return _cue(S, sound, x, gain_db, pitch, meta)


# The picture stands slabs, sods and plates for slots 0 to this less one; a body past it has a scrape and a thud, and no crack.
func drawn_slots(S: SimState) -> int:
	return int(_plough.slots(S)) if _plough != null else DRAWN_WITHOUT


# how far down the line for a place: a player's own body first, then a pack body by its distance to the nearest player
func _rank(S: SimState, i: int) -> float:
	var f = S.fighters[i]
	if _is_fighter(f):
		return -1.0
	var d: float = INF
	for p in S.fighters:
		if _is_fighter(p) and not p.out:      # (an empty seat is parked)
			d = minf(d, absf(SimWrap.sdx(p.x, f.x)))
	return d


# every slot in that order, so a free place goes to the first of them that wants it
func _order(S: SimState) -> Array:
	var rank: Array = []
	var order: Array = []
	for i in range(S.fighters.size()):
		rank.append(_rank(S, i))
		order.append(i)
	order.sort_custom(func(a, b): return rank[a] < rank[b] if rank[a] != rank[b] else a < b)
	return order


# the held pack body to give up to a player: the farthest (-1: players hold them all)
func _farthest(S: SimState, held: Dictionary) -> int:
	var out: int = -1
	var far: float = -1.0
	for k in held:
		var r: float = _rank(S, int(k))
		if r > far:
			far = r
			out = int(k)
	return out


# the kind that stands names its own sound; a slab's ("") is the ground's
func _piece(K: Dictionary, F: Dictionary) -> String:
	var id: String = String(K.piece)
	return id if id != "" else String(F.piece)


# a piece is never quieter than the floor, after the random spread a cue is made with
func _piece_cue(S: SimState, sound: String, x: float, gain_db: float, pitch: float):
	var c = _cue(S, sound, x, gain_db, pitch, cfg.piece)
	c.gain_db = maxf(c.gain_db, float(cfg.piece.floor_db))
	return c


func _cue(S: SimState, sound: String, x: float, gain_db: float, pitch: float, meta: Dictionary):
	return cues.make_cue(sound, x, WorldTerrain.groundY(S, x), gain_db, pitch, int(meta.priority), "Sfx", String(meta.cls), int(meta.cap), String(meta.caption), S)


func _stop_group(out: Array, group: String, fade_ms: int) -> void:
	var s = cues.Cue.new()
	s.stop_group = group
	s.fade_ms = fade_ms
	out.append(s)
