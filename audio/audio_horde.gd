class_name AudioHorde
extends RefCounted
## The sounds of the horde, first size (docs/audio/horde-sounds.md; the cues are Encounter's, sim/director/horde.gd). Reads the sim's cue
## events and never writes the sim; created and called by AudioCues; every number is in data/horde_cues.json. With the horde off the sim sends
## no horde cue, so this does nothing. The pack body's kind and the swing's weight are read off the body's own `hd` when the cue is for it;
## the one horde class it asks is DirHorde, for whether the rear-third rule is on.
##
## A rule is looked up by the cue's text, and by its source where the source says more (a wind-up from behind): "text/source", then "*/source",
## then "text", then "*". A rule is sounds (layers of existing recipes, each at its own level and pitch) or `silent` with its reason.

const PATH := "res://audio/data/horde_cues.json"
const KINDS: Array = ["", "fodder", "bruiser", "speedster"]

var cfg: Dictionary = {}
var cues                                   # AudioCues
var _fallen: Dictionary = {}               # slot -> true: a body that has fallen once, so its second word (away) is not a second fall
var _knocks: Dictionary = {}               # player slot -> the sim ticks its change knocks sounded on, the last window's worth
var _halves: Array = []                    # this batch's flurry halves, {actor, source}, each used up by the light hit it belongs to
var _carried: Dictionary = {}              # flight slot -> the place its body left in this batch (the body's keys stay with the place)
var _guards: Array = []                    # this batch's guarding bruisers (their slots), each used up by the hit it met
var _catches: Dictionary = {}              # slot -> the number of this batch's catch on a broken body, used up by its hit
var _slammed: Array = []                   # this batch's slam landings (the bodies' slots): their craters wait for them
var _finished: Dictionary = {}             # slot -> {x, y, air}: a body an aimed finish sent, where it was last seen, until it is counted down (counting it moves it away)
var _charging: Dictionary = {}             # player slot -> {hum, mid, full}: a held charged strike, and what of it has sounded
var _charged: Dictionary = {}              # player slot -> {level, tick}: a released charge of level 2 or 3, waiting for its blow to land

var _beamed: Dictionary = {}              # pack slot -> the seat whose beam damaged it, this batch
var _swept: Dictionary = {}               # pack slot -> true: a beam touched it this batch, so its fall is the sweep's
var _now: Dictionary = {}                 # seat -> [this batch's rush cue, bodies it has beyond the first]
var _sweeps: Dictionary = {}              # seat -> the tick its beam last touched a pack body

var _inset_last: Dictionary = {}          # kind -> the tick its last partner inset sounded
var _inset_wait: Array = []               # [{cue, since}]: insets waiting for a tell to be over


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)


func reset() -> void:
	_fallen.clear()
	_knocks.clear()
	_halves.clear()
	_guards.clear()
	_catches.clear()
	_slammed.clear()
	_finished.clear()
	_charging.clear()
	_charged.clear()
	_beamed.clear()
	_swept.clear()
	_now.clear()
	_sweeps.clear()
	_inset_last.clear()
	_inset_wait.clear()


func enabled() -> bool:
	return bool(cfg.get("enabled", false))


## The fall flight (docs/sim/fall-flight-api.md; GB-019, behind horde.json flight): on cue horde_carry the felled body in place `text` and the
## away body in flight slot `actor` change slots, and the sim renames this tick's events to match. So whatever is held by slot changes with
## them, before any event of the tick is read: the flight is heard as if it had stayed in its place. With the switch off the cue never comes.
func begin(events: Array) -> void:
	_halves.clear()
	_carried.clear()
	_guards.clear()
	_catches.clear()
	_slammed.clear()
	_beamed.clear()
	_swept.clear()
	_now.clear()
	for e in events:
		if enabled() and String(e.type) == "cue" and String(e.kind) == "horde_fall" and String(e.text) == "down" and _finished.has(int(e.actor)):
			_slammed.append(int(e.actor))      # its landing's crater waits for the body, as a slam's does
		if enabled() and String(e.type) == "cue" and String(e.kind) == "horde_slam":
			_slammed.append(int(e.actor))
		if enabled() and String(e.type) == "cue" and String(e.kind) == "horde_juggle":
			_catches[int(e.actor)] = int(String(e.text))
		if enabled() and String(e.type) == "cue" and String(e.kind) == "horde_guard":
			_guards.append(int(e.actor))
		if enabled() and String(e.type) == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "half":
			_halves.append({"actor": int(e.actor), "source": String(e.source)})
		if String(e.type) == "cue" and String(e.kind) == "horde_carry":
			var a: int = int(e.actor)
			var b: int = int(String(e.text))
			_carried[a] = b
			swap_slots(_fallen, a, b)
			swap_slots(_finished, a, b)
			cues.world.carried(a, b)


## The flurry (GB-020; docs/design/rulings-2026-12-11.md section 7, behind horde.json blow.flurry): a light that counts half on a grunt says so on its
## cue (horde_blow "half", its actor the seat, its source the body's keys), and the light's hit sound is made lighter: the brawl asks here, for each
## light hit it makes, whether this one is a half, and if so plays the sound and level the rule `half` names in place of the plain light's. The cue makes
## no sound of its own. Each half is used once, by the hit of its seat on the body with those keys (this batch's damage events). Null: not a half.
func take_half(S: SimState, attacker: int, victim: int):
	if _halves.is_empty() or victim < 0 or victim >= S.fighters.size():
		return null
	var keys: String = String(S.fighters[int(_carried.get(victim, victim))].keys)      # the keys it had when the half was said
	for i in range(_halves.size()):
		if int(_halves[i].actor) == attacker and String(_halves[i].source) == keys:
			_halves.remove_at(i)
			var rule: Dictionary = rule_for("horde_blow", "half", "")
			return rule.layers[0] if rule.has("layers") else null
	return null


## A bruiser's guard (GD rulings-2026-12-20 section 1; behind horde.json toughByWave): the body says horde_guard when a blow meets its guard and
## counts half. The brawl asks here for each hit it makes: the guard's rule (what it changes on the blocked sound) if this one met the guard,
## null if not. The cue makes no sound of its own, so the two can come in either order in a tick.
func take_guard(victim: int):
	var i: int = _guards.find(victim)
	if i < 0:
		return null
	_guards.remove_at(i)
	var rule: Dictionary = rule_for("horde_guard", "front", "")
	return rule.layers[0] if rule.has("layers") else null


## The juggle's climb (GD rulings-2026-12-20 section 2; behind horde.json juggle.enabled): a catch on a broken body is the fight's own hit, a step
## higher and louder for each catch of the run, so the count can be heard. The body says horde_juggle with the catch's number, after its damage in
## the same tick. The brawl asks here for each hit it makes: {gain_db, pitch} to add, or null. The data's `juggle` block says the step and where it stops.
func take_climb(victim: int):
	if not _catches.has(victim) or not cfg.has("juggle"):
		return null
	var J: Dictionary = cfg.juggle
	var n: int = mini(int(_catches[victim]), int(J.most))
	_catches.erase(victim)
	return {"gain_db": float(J.db) * n, "pitch": pow(2.0, float(J.semitones) * n / 12.0)}


## A slam digs a crater in the tick it lands, at the body, and its crash buries the slam's own sound (15 dB over it, measured). So for that
## crater only: {gain_db, ticks} to turn it down and start it late, the body heard first and the ground after. {} for any other crater.
func slam_crater(S: SimState, x: float) -> Dictionary:
	if not cfg.has("juggle"):
		return {}
	for a in _slammed + _finished.keys():      # (an aimed finish digs as it lands, a few ticks before it is counted)
		if a >= 0 and a < S.fighters.size() and absf(SimWrap.sdx(S.fighters[a].x, x)) < 100.0:
			return {"gain_db": float(cfg.juggle.get("crater_db", 0.0)), "ticks": int(cfg.juggle.get("crater_ticks", 0))}
	return {}


## A by-slot record after slots a and b change bodies.
static func swap_slots(D: Dictionary, a: int, b: int) -> void:
	var at_a = D.get(a)
	var at_b = D.get(b)
	D.erase(a)
	D.erase(b)
	if at_a != null:
		D[b] = at_a
	if at_b != null:
		D[a] = at_b


## Every horde cue, by its rule. Returns nothing for a kind it does not know.
func on_cue(S: SimState, e, out: Array) -> void:
	if not enabled():
		return
	var kind: String = String(e.kind)
	if kind == "beam_touch":
		_sweep(S, e, out)
		return
	if kind == "beam_fire":
		_sweeps.erase(int(e.actor))      # a new beam: its first body gets the rush again
		return
	if kind == "stick_stage":
		_charge_stage(S, e, out)      # the fight's ladder, climbed by a Pile-On hold
		return
	if not (kind.begins_with("horde_") or kind.begins_with("juggle_")) or not cfg.cues.has(kind):      # (juggle_*: SimJuggle's, a pack body's flight)
		return
	var a: int = int(e.actor)
	var text: String = String(e.text)
	if kind == "horde_arrive":
		_fallen.erase(a)
		_finished.erase(a)
	elif kind == "horde_finish":
		if a >= 0 and a < S.fighters.size():
			_finished[a] = {"x": S.fighters[a].x, "y": S.fighters[a].y, "air": false}
	elif kind == "horde_fall":
		if text == "down" and _finished.has(a):
			_stopped(S, a, String(e.source), out)
			return
		if _swept.has(a):      # felled by the beam: the sweep is its sound, and its landing stays silent
			if text == "launched":
				_fallen[a] = true
			return
		# A medium blow sends a body (its fall) and the body is away when it lands (the same word again); a heavy launches it (its fall)
		# and it is away when it lands (the word "sent"). Only the first is a fall.
		if text == "sent" and _fallen.has(a):
			_fallen.erase(a)
			return
		if text == "sent" or text == "launched":
			_fallen[a] = true
	if kind == "horde_blow" and text == "half":
		return      # the light's own hit is made lighter (take_half); the cue is not a sound
	if kind == "horde_guard":
		return      # the blow's own hit is made a blocked one (take_guard)
	if kind == "horde_wind" and String(e.source) == "behind" and cfg.has("rear") and DirHorde.rearOn():
		_rear(S, text, S.fighters[a] if a >= 0 and a < S.fighters.size() else S.fighters[0], out)
		return
	if kind == "horde_charge":
		_charge(S, a, text, String(e.source), out)
		return
	var rule: Dictionary = rule_for(kind, text, String(e.source))
	if rule.is_empty() or rule.has("silent"):
		return
	var f = S.fighters[a] if a >= 0 and a < S.fighters.size() else S.fighters[0]
	if kind == "horde_target":
		_target(S, e, a, rule, out)
		return
	var db: float = 0.0
	var pitch: float = 1.0
	var who: String = ""
	match String(rule.get("kind", "")):
		"text":
			who = text
		"source":
			who = String(e.source)
		"actor":
			who = _kind_of(f)
	if who != "":
		pitch *= float(rule.get("kind_pitch", {}).get(who, 1.0))
		db += float(rule.get("kind_db", {}).get(who, 0.0))
	if rule.has("weight_pitch"):
		pitch *= float(rule.weight_pitch.get(str(_weight_of(f)), 1.0))
	_emit(S, rule, f.x, f.y, db, pitch, out)


# ---- the finish that goes where it's aimed (Game Design, rulings-2026-12-20 section 2a; sim/director/finish.gd, off unless juggle.finish.enabled)

## Once a tick (note_tells): where each sent body is, while it is still on the field.
func _track_finished(S: SimState) -> void:
	for a in _finished:
		if a < 0 or a >= S.fighters.size() or S.fighters[a].out:
			continue
		var f = S.fighters[a]
		_finished[a] = {"x": f.x, "y": f.y, "air": f.state == "launched" and f.y - WorldTerrain.groundY(S, f.x) > float(cues.tear.cfg.heap.airborne_above)}


## Is this body one an aimed finish sent and nothing has counted yet?
func sent_body(slot: int) -> bool:
	return _finished.has(slot)


## A sent body is counted down: its own thud where it stopped, unless it was still in the air (the count ran out on a flight). The skid's
## tear gives no heap here: the count moves the body off the field before the tear sees it stop.
func _stopped(S: SimState, a: int, who: String, out: Array) -> void:
	var at: Dictionary = _finished[a]
	_finished.erase(a)
	if bool(at.air):
		return
	var rule: Dictionary = rule_for("horde_fall", "finished", "")
	if rule.is_empty() or rule.has("silent"):
		return
	_emit(S, rule, float(at.x), float(at.y), float(rule.get("kind_db", {}).get(who, 0.0)), float(rule.get("kind_pitch", {}).get(who, 1.0)), out)


# ---- charged strikes (Game Design, rulings-2026-12-20 section 5; data/fight/horde.json charge; docs/audio/horde-sounds.md). B and
# the stick's strike are held and thrown at their release. The hold says horde_charge "start", climbs the fight's ladder (stick_stage) and
# ends in "release" (its source the level) or "spoiled". Nothing sounds at the press, so a tap sounds as it did.

func _charge(S: SimState, a: int, text: String, source: String, out: Array) -> void:
	if a < 0 or a >= S.fighters.size() or not cfg.has("charge"):
		return
	match text:
		"start":
			_charging[a] = {"hum": false, "mid": false, "full": false}
			_charged.erase(a)      # an older blow that never landed
		"release":
			_cut_charge(a, out)
			var level: int = int(source)
			if cfg.charge.heavier.has(str(level)):
				_charged[a] = {"level": level, "tick": S.tick}
		"spoiled":
			_cut_charge(a, out)
			_charged.erase(a)
			var rule: Dictionary = rule_for("horde_charge", "spoiled", "")
			if rule.is_empty() or rule.has("silent"):
				return
			var f = S.fighters[a]
			var made: Array = []
			_emit(S, rule, f.x, f.y, 0.0, 1.0, made)
			var wait: int = int(cfg.charge.spoil_ticks)
			for c in made:      # the blow that spoiled it is heard first
				if wait > 0:
					cues.brawl.later(c, wait)
				else:
					out.append(c)


## The hum ends with the hold, however it ended.
func _cut_charge(a: int, out: Array) -> void:
	if _charging.has(a) and bool(_charging[a].hum):
		var stop = cues.Cue.new()
		stop.stop_group = "hcharge.%d" % a
		stop.fade_ms = int(cfg.charge.hum.stop_ms)
		out.append(stop)
	_charging.erase(a)


## A stage of a held strike: the hum from level 1, one quiet tick at level 2, and the fight's full-charge tick at the top the hold can
## reach (its stage count, no higher than `top`: a Pile-On blow stops growing at level 3). A stage the energy cannot pay is the dull knock.
## With the co-op set on, its own stage ticks and knock play, so these stand down and only the hum is added.
func _charge_stage(S: SimState, e, out: Array) -> void:
	var a: int = int(e.actor)
	if not _charging.has(a):
		return
	var C: Dictionary = cfg.charge
	var state: Dictionary = _charging[a]
	var f = S.fighters[a]
	var stage: int = int(float(e.k))
	var top: int = mini(int(float(e.n)), int(C.top))
	if stage >= 1 and not state.hum:
		state.hum = true
		var hum = _one_shot(S, C.hum, f.x, f.y)
		hum.group = "hcharge.%d" % a
		out.append(hum)
	if cues.coop.enabled():
		return
	if String(e.source) == "capped":
		out.append(_one_shot(S, C.capped, f.x, f.y))
	if stage >= top and top >= 1:
		if not state.full:
			state.full = true
			out.append(_one_shot(S, C.full, f.x, f.y))
	elif stage == 2 and not state.mid:
		state.mid = true
		out.append(_one_shot(S, C.tick, f.x, f.y))


func _one_shot(S: SimState, L: Dictionary, x: float, y: float):
	return cues.make_cue(String(L.sound), x, y, float(L.gain_db), float(L.get("pitch", 1.0)), int(L.priority), String(L.get("bus", "Sfx")), String(L.cls), int(L.cap), String(L.get("caption", "")), S)


## The blow of a charge of level 2 or 3 lands: the brawl asks here for the attacker's heavy hit, and adds what this returns. Once a release.
func take_charged(S: SimState, attacker: int):
	if not _charged.has(attacker):
		return null
	var c: Dictionary = _charged[attacker]
	_charged.erase(attacker)
	if S.tick - int(c.tick) > int(cfg.charge.hit_within):
		return null
	var H: Dictionary = cfg.charge.heavier[str(c.level)]
	return {"gain_db": float(H.db), "pitch": float(H.pitch), "under": H.get("under")}


# ---- a beam through a crowd (Game Design, rulings-2026-12-20 section 5; data/fight/horde.json beams; docs/audio/horde-sounds.md). The sim
# damages each pack body the beam's front passes and says beam_touch for it, a few ticks apart. One tearing rush for the beam, louder
# with every body it takes at once and with its stage, then a small thud for each body after; no hit or fall sound a body.

## Is this damage a beam's on a pack body? Then the sweep is its sound. The shooter is kept for the touch that follows.
func swept_damage(S: SimState, e) -> bool:
	if not enabled() or not cfg.has("sweep") or String(e.kind) != "beam":
		return false
	var v: int = int(e.victim)
	if v < 0 or v >= S.fighters.size() or S.fighters[v].hd == null or S.fighters[v].hd.kind == 0:
		return false
	_beamed[v] = int(e.attacker)
	return true


func _sweep(S: SimState, e, out: Array) -> void:
	var a: int = int(e.actor)
	if not cfg.has("sweep") or a < 0 or a >= S.fighters.size() or S.fighters[a].hd == null or S.fighters[a].hd.kind == 0:
		return      # a fighter in a beam: the fight's own sounds
	_swept[a] = true
	var W: Dictionary = cfg.sweep
	var f = S.fighters[a]
	var by: int = int(_beamed.get(a, -1))
	if _now.has(by):      # more bodies on the same tick: the one rush, louder
		var n: int = int(_now[by][1]) + 1
		if n <= int(W.more_most):
			_now[by][0].gain_db += float(W.more_db)
		_now[by][1] = n
	elif _sweeps.has(by) and S.tick - int(_sweeps[by]) <= int(W.window_ticks):
		out.append(_one_shot(S, W.each, f.x, f.y))
	else:
		var rush = _one_shot(S, W.rush, f.x, f.y)
		rush.gain_db += float(W.stage_db) * float(clampi(int(String(e.source)), 1, int(W.stage_most)) - 1)
		if int(W.delay_ticks) > 0:      # the beam's own blast is heard first, then the rush through them
			cues.brawl.later(rush, int(W.delay_ticks))
		else:
			out.append(rush)
		_now[by] = [rush, 0]
	_sweeps[by] = S.tick


# ---- the partner inset (Game Design, rulings-2026-12-20 section 8; Camera's strip; docs/audio/partner-inset-plan.md). Two low cues as the strip
# opens, one for the partner in danger (stakes) and one for a big moment (awesome), at the listener, under the fight, and never over a tell.

## A tell is a one-shot sound of rank `tell_rank` or more (the rear warning, the brink call, a perfect block, the wave's horn, a knock-out; not a bed): the tick
## it was made is kept. An inset waiting behind one plays on the first tick that is `tell_ticks` clear of the last tell, and is dropped after `wait_most`.
func note_tells(S: SimState, out: Array) -> void:
	_track_finished(S)
	if not cfg.has("inset"):
		return
	for c in out:
		if int(c.priority) >= int(cfg.inset.tell_rank) and not String(c.cls).begins_with("inset.") and String(c.sound) != "" and not c.loop and not c.update and not String(c.sound).begins_with("amb."):
			cues.last_tell = S.tick
			break
	var keep: Array = []
	for w in _inset_wait:
		if S.tick - int(cues.last_tell) >= int(cfg.inset.tell_ticks):
			out.append(w.cue)
		elif S.tick - int(w.since) <= int(cfg.inset.wait_most):
			keep.append(w)
	_inset_wait = keep


## Asks for an inset's cue: made for every stakes moment of the partner (with or without a strip, unless it is in your own picture), and for an awesome one only when its strip opens (an unknown kind or partner, or the same kind again within `floor_ticks`, asks for nothing). It is not returned: it sounds from the
## consume of the same tick, once that tick's own tells are known, and waits until `tell_ticks` after the last one (checked each tick, so a newer tell holds it
## again), so it never plays over one. Another kind is not held by the first. Returns an empty list (kept as a list so a host that plays it is as right).
func partner_inset(S: SimState, kind: String, slot: int) -> Array:
	var out: Array = []
	if not enabled() or not cfg.has("inset") or not cfg.inset.has(kind) or slot < 0 or slot >= S.fighters.size():
		return out
	var I: Dictionary = cfg.inset
	if S.tick - int(_inset_last.get(kind, -999999)) < int(I.floor_ticks):
		return out
	_inset_last[kind] = S.tick
	var cue = _one_shot(S, I[kind], S.fighters[slot].x, S.fighters[slot].y)
	cue.ambient = true      # the strip is a picture of somewhere else: the cue is in the middle, not at the partner
	cue.muffled = false
	cue.group = "inset.%d" % slot      # UI names the caption's partner from the group, as it does a voice's fighter (heard at the listener, so the nearest fighter would be wrong); one inset voice a partner
	_inset_wait.append({"cue": cue, "since": S.tick})      # it sounds from this tick's consume (note_tells), once the tick's own tells are known
	return out


# ---- a blow from the rear third (docs/design/rulings-2026-12-13.md section 5; behind data/fight/horde.json play.rear). With that switch on the
# pack swings from behind rarely (about 5 a minute a player, never closer than 8 s at one player at Medium) and every such swing is warned, so
# the warning is made to be heard: its own bus, the rest dipped for a third of a second. With the switch off, */behind as before.

## One warning for one warned swing. `keys` is the warned seat ("p1", "p2"). Two seats in play share one set of speakers, so the second's
## is higher (seat_pitch) and the dip shallower; a voice per seat, so one player's warning never cuts the other's. It comes from the
## attacker's side, the pan held, and is never cut by distance.
func _rear(S: SimState, keys: String, f, out: Array) -> void:
	var R: Dictionary = cfg.rear
	var O: Dictionary = R.options[String(R.pick)]
	var two: bool = both_seats(S)
	var pitch: float = float(R.seat_pitch.get(keys, 1.0)) if two else 1.0
	var db: float = float(O.dip_db_two) if two else float(O.dip_db)
	var duck: Array = []
	if db < 0.0:
		for bus in R.dip_buses:
			duck.append({"bus": String(bus), "db": db, "ms": int(O.dip_ms)})
	for i in range(O.layers.size()):
		var L: Dictionary = O.layers[i]
		var c = cues.make_cue(String(L.sound), f.x, f.y, float(L.gain_db), float(L.pitch) * pitch, int(R.priority), String(R.bus), String(R.cls), int(R.cap), String(R.caption), S)
		c.far = R.far
		c.group = "%s.%s.%d" % [String(R.cls), keys, i]
		c.duck = duck
		out.append(c)


## Both seats have a player: a seat with nobody on it carries the computer's hand and is parked.
static func both_seats(S: SimState) -> bool:
	return S.fighters.size() > 1 and S.fighters[0].ai == null and S.fighters[1].ai == null


# ---- the roof send (docs/design/rulings-2026-12-11.md section 1; World's, behind data/biomes/roof.json): a felled body down through a house.
# Not a sim cue: AudioScene reads the building events and asks here, so these stand in for its plain hit and the holed house's crack.

## Is this building_hit a roof send's entry? False with World's switch off (nothing of the event is read then), with these sounds off, and for
## any other hit: the body must carry the roof send's mark and the building must be a house.
func roof_entry(S: SimState, e) -> bool:
	if not enabled() or not cfg.cues.has("horde_roof") or not WorldBrunt.roofOn():
		return false
	if e.get("actor") == null or e.get("b") == null:      # a staged event of a check, naming no body
		return false
	var a: int = int(e.actor)
	var b: int = int(e.b)
	return a >= 0 and a < S.fighters.size() and b >= 0 and b < S.buildings.size() and WorldBrunt.isHouse(S.buildings[b]) and S.fighters[a].splashed.has(WorldBrunt.MARK_ROOF)


## The crash at the roof, and the settling of a house the send only holed. Returns true for a holed house, which still stands: its crack is the
## settling. A house brought down is left to the buildings' own collapse.
func roof_crash(S: SimState, e, out: Array) -> bool:
	var b = S.buildings[int(e.b)]
	var R: Dictionary = cfg.cues.horde_roof
	_emit(S, R.crash, float(e.x), float(e.y), 0.0, 1.0, out)
	var holed: bool = b.alive and WorldBrunt.holed(b)
	if holed:
		_emit(S, R.settle, float(e.x), float(e.y), 0.0, 1.0, out)
	return holed


## A rule's layers as cues at a place.
func _emit(S: SimState, rule: Dictionary, x: float, y: float, db: float, pitch: float, out: Array, group: String = "") -> void:
	for L in rule.layers:
		var c = cues.make_cue(String(L.sound), x, y, float(L.gain_db) + db, float(L.pitch) * pitch, int(rule.priority), String(rule.get("bus", "Sfx")), String(rule.cls), int(rule.cap), String(rule.get("caption", "")), S)
		c.ambient = bool(rule.get("ambient", false))
		if rule.has("far"):
			c.far = rule.far
		if group != "":
			c.group = group
		out.append(c)


## A player's target changes (cue horde_target; its source is "keys|had|own", Encounter's w11-kept-target). The sound is only a back-up to the
## body's own turn, so it is rationed: see target_limit in the data. It comes from the new target's side (its place), the pan held to a rule's `far`.
func _target(S: SimState, e, a: int, rule: Dictionary, out: Array) -> void:
	if a < 0 or a >= S.fighters.size() or not _allowed(S, a, rule):
		return
	var f = S.fighters[a]
	var keys: String = String(e.source).split("|")[0]
	var at: Vector2 = Vector2(f.x, f.y)
	if keys != "":
		for g in S.fighters:
			if String(g.keys) == keys:
				at = Vector2(g.x, g.y)
	_emit(S, rule, at.x, at.y, 0.0, 1.0, out, "horde.target.%d" % a)


## May this player's knock sound now? At most one in gap_ticks, or (a change they did not cause) one in gap_uncaused_ticks; never more than
## most_in_window in window_ticks. Counted only when it sounds.
func _allowed(S: SimState, a: int, rule: Dictionary) -> bool:
	if not bool(rule.get("limit", false)):
		return true
	var L: Dictionary = cfg.target_limit
	var gap: int = int(L.gap_uncaused_ticks) if bool(rule.get("uncaused", false)) else int(L.gap_ticks)
	var keep: Array = []
	for t in _knocks.get(a, []):
		if S.tick - int(t) < int(L.window_ticks):
			keep.append(int(t))
	var last: int = int(keep.back()) if not keep.is_empty() else -1000000
	if S.tick - last < gap or keep.size() >= int(L.most_in_window):
		_knocks[a] = keep
		return false
	keep.append(S.tick)
	_knocks[a] = keep
	return true


## The rule for a cue: its text and source, then the source alone, then the text, then any. A target change names its rule by cause and by the
## two facts in its source (the player had a target; their own blow felled it).
func rule_for(kind: String, text: String, source: String) -> Dictionary:
	var R: Dictionary = cfg.cues.get(kind, {})
	if kind == "horde_target":
		var f: PackedStringArray = source.split("|")
		var had: bool = f.size() > 1 and f[1] == "1"
		var own: bool = f.size() > 2 and f[2] == "1"
		var key: String = text + ("/had" if had else "/none") if (text == "point" or text == "press") else (text + ("/own" if own else "/other") if text == "fall" else text)
		if key == "fall/other" and f[0] == "":
			key = "fall/gone"   # nobody was taken: the same knock, said as the target gone and never as a new one
		return R.get(key, {})
	for key in [text + "/" + source, "*/" + source, text, "*"]:
		if source == "" and (String(key).ends_with("/") or String(key) == "*/"):
			continue
		if R.has(key):
			return R[key]
	return {}


## The pack kind of a body, read off its own horde part ("" when it has none).
func _kind_of(f) -> String:
	var hd = f.get("hd")
	return KINDS[int(hd.kind)] if hd != null and int(hd.kind) >= 0 and int(hd.kind) < KINDS.size() else ""


func _weight_of(f) -> int:
	var hd = f.get("hd")
	return int(hd.w) if hd != null else 1
