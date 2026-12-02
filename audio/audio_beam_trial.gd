class_name AudioBeamTrial
extends RefCounted
## The sound of the beam trial (docs/audio/beam-trial.md; Encounter's DirBeamSpace). Reads the sim's cues, never writes the
## sim. Created and called by AudioCues; numbers in data/beam_trial_cues.json. On only while that file's `enabled` AND the
## trial's own switch (data/director/interrupts.json beamPlays.space.enabled) are both true; off, it does nothing at all.
##
##   * the drain: while a body is inside a beam (cue beam_inside, every tick) one looped layer on it, swelling and rising
##     the longer it stays; the sim's damage for those ticks makes no hit sound of its own (never a tap per tick);
##   * the pressure: while a stick is held toward the rival (struggle_hold, at each pulse) a looped grind at the meeting
##     point, higher when the listener is the one pushing, lower when the rival is;
##   * the count-in (beam_pulse "countin", beam_surge "countin"), the caught flick (a rising or a falling surge) and a double
##     thump on each pulse while the listener is losing badly;
##   * AudioTug asks advantage() so that the struggle's bed and pulse rise as the listener gains and fall as it loses;
##   * the distant impact (data `distant`): at the end (or cut) of a beam's carry-on (cue carry_on), usually screens away, a
##     low far-off blast at that end, heavier the more the carry-on's line knocked down. Skipped only when it ended on screen
##     and nothing fell (AudioVoices knows the screen).

const PATH := "res://audio/data/beam_trial_cues.json"

var cfg: Dictionary = {}
var cues                                   # AudioCues
var force: int = -1                        # a tool's switch for the trial: -1 as the data says, 0 off, 1 on
var _inside: Dictionary = {}               # victim slot -> true: bodies a beam_inside cue names this tick
var _drain: Dictionary = {}                # slot -> {last, total, per, guard, sent}
var _press: bool = false
var _press_until: int = 0
var _press_sent: int = 0
var _press_db: float = 0.0
var _press_pitch: float = 1.0
var _pulse_mid: float = -1.0              # the point as the last pulse gave it, before that pulse's holds
var _carry: Dictionary = {}               # slot -> {t0, lines: [[x, dx]]}: carry-ons running
var _falls: Array = []                    # {t, b, x, w, extra}: buildings that gave way lately


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)


func reset() -> void:
	_inside.clear()
	_drain.clear()
	_press = false
	_press_until = 0
	_press_sent = 0
	_pulse_mid = -1.0
	_carry.clear()
	_falls.clear()


## The trial's own switch, as the sim reads it.
static func sim_on() -> bool:
	return bool(DirBeamPlay.data().get("space", {}).get("enabled", false))


func on() -> bool:
	return bool(cfg.get("enabled", false)) and (sim_on() if force < 0 else force == 1)


## Before the tick's events: which bodies a beam is inside (the damage events come before their beam_inside cue).
func begin(events: Array) -> void:
	_inside.clear()
	if not on():
		return
	var far: bool = bool(cfg.get("distant", {}).get("enabled", false))
	for e in events:
		var t: String = String(e.type)
		if t == "cue" and String(e.kind) == "beam_inside":
			_inside[int(e.actor)] = true
		elif far and (t == "building_stage" or t == "building_fall"):
			_note_fall(e, t)


## The drain's own damage: the beam's share on a body the beam is inside this tick. It gets no hit sound.
func covers(e) -> bool:
	return String(e.kind) == "beam" and _inside.has(int(e.victim))


## Who the struggle is heard from: the one human of the two, else the lower slot.
func listener(S: SimState, a: int, b: int) -> int:
	var ha: bool = _human(S, a)
	var hb: bool = _human(S, b)
	if ha != hb:
		return a if ha else b
	return mini(a, b)


func _human(S: SimState, slot: int) -> bool:
	return slot >= 0 and slot < S.fighters.size() and S.fighters[slot].ai == null


## -1 (the listener is about to be overwhelmed) to 1 (the rival is). mid is 0 at a's hands and 1 at d's.
func advantage(S: SimState, a: int, d: int, mid: float) -> float:
	var w: float = clampf((mid - 0.5) * 2.0, -1.0, 1.0)
	return w if listener(S, a, d) == a else -w


func on_cue(S: SimState, e, out: Array) -> void:
	if not on():
		return
	match String(e.kind):
		"beam_inside":
			_inside_tick(S, e, out)
		"struggle_hold":
			_hold(S, e, out)
		"beam_pulse":
			_pulse(S, e, out)
		"beam_surge":
			_surge(S, e, out)
		"beam_struggle", "beam_end":
			_stop_press(out)
		"carry_on":
			_carry_on(S, e, out)


## Once a tick after the events: end what has run out, and keep what is still sounding fed (a loop that stops being fed
## fades by itself: AudioVoices ttl_ms, so a pause or a rematch leaves nothing droning).
func after(S: SimState, out: Array) -> void:
	if not on():
		return
	var D: Dictionary = cfg.drain
	for slot in _drain.keys():
		var st: Dictionary = _drain[slot]
		if S.tick - int(st.last) > int(D.hold_ticks):
			_stop(out, "beamdrain.%d" % slot, int(D.fade_ms))
			_drain.erase(slot)
		elif S.tick - int(st.sent) >= int(D.update_every):
			st.sent = S.tick
			out.append(_drain_cue(S, slot, st, true))
	if _press:
		var P: Dictionary = cfg.pressure
		if S.tick > _press_until:
			_stop_press(out)
		elif S.tick - _press_sent >= int(P.refresh_ticks):
			_press_sent = S.tick
			out.append(_press_cue(S, true, int(P.ramp_ms)))


# ---- the drain

func _inside_tick(S: SimState, e, out: Array) -> void:
	var slot: int = int(e.actor)
	if slot < 0 or slot >= S.fighters.size():
		return
	var D: Dictionary = cfg.drain
	var per: float = float(e.amount)
	var guard: bool = String(e.text) == "guard"
	if not _drain.has(slot):
		var st := {"last": S.tick, "total": per, "per": per, "guard": guard, "sent": S.tick}
		_drain[slot] = st
		var start = _drain_cue(S, slot, st, false)
		start.gain_db = float(D.start_db)
		start.caption = String(D.caption)
		out.append(start)
		out.append(_drain_cue(S, slot, st, true))
		return
	var st2: Dictionary = _drain[slot]
	st2.last = S.tick
	st2.total = float(st2.total) + per
	st2.per = lerpf(float(st2.per), per, 0.3)      # smoothed: the beam's last small share must not drop the level
	st2.guard = guard


func _drain_cue(S: SimState, slot: int, st: Dictionary, update: bool):
	var D: Dictionary = cfg.drain
	var f = S.fighters[slot]
	var deep: float = clampf(float(st.total) / float(D.swell_full), 0.0, 1.0)
	var db: float = float(D.gain_db) + float(D.gain_db_per_ln) * log(maxf(float(st.per), 0.05) / float(D.ref_amount)) + float(D.swell_db) * deep
	var pitch: float = lerpf(float(D.pitch_low), float(D.pitch_high), deep)
	if bool(st.guard):
		db += float(D.guard_db)
		pitch *= float(D.guard_pitch)
	var c = _loop(String(D.sound), Vector2(f.x, f.y), clampf(db, float(D.gain_db_min), float(D.gain_db_max)), pitch, int(D.priority), "beam.drain", 2, "beamdrain.%d" % slot, int(D.ttl_ms))
	c.update = update
	c.loop = not update
	c.ramp_ms = int(D.ramp_ms)
	return c


# ---- the struggle: pressure, count-in, surge, danger

func _hold(S: SimState, e, out: Array) -> void:
	var who: int = int(e.actor)
	var other: int = int(e.target)
	if who < 0 or who >= S.fighters.size():
		return
	var P: Dictionary = cfg.pressure
	var mine: bool = listener(S, who, other) == who
	_press_pitch = float(P.pitch_mine) if mine else float(P.pitch_theirs)
	if String(e.text) == "both" and absf(float(e.x) - _pulse_mid) < 0.0001:
		_press_pitch = 1.0      # both hold and the point did not move: nobody's grind, at its own pitch
	_press_db = float(P.gain_db) + (float(P.both_db) if String(e.text) == "both" else 0.0)
	_press_until = S.tick + int(P.keep_ticks)
	_press_sent = S.tick
	if not _press:
		_press = true
		var start = _press_cue(S, false, 0)
		start.gain_db = float(P.start_db)
		out.append(start)
	out.append(_press_cue(S, true, int(P.ramp_ms)))


func _press_cue(S: SimState, update: bool, ramp_ms: int):
	var P: Dictionary = cfg.pressure
	var c = _loop(String(P.sound), _meet(S), _press_db, _press_pitch, int(P.priority), "beam.press", 1, "beampress", int(P.ttl_ms))
	c.update = update
	c.loop = not update
	c.ramp_ms = ramp_ms
	return c


## The meeting point (the struggle's own, else the first body's place).
func _meet(S: SimState) -> Vector2:
	if cues.tug.is_on():
		return cues.tug.point(S)
	for f in S.fighters:
		return Vector2(f.x, f.y)
	return Vector2.ZERO


func _stop_press(out: Array) -> void:
	if not _press:
		return
	_press = false
	_stop(out, "beampress", int(cfg.pressure.fade_ms))


## The count-in's two beats are a wood knock; later pulses are AudioTug's, with the danger thump when the listener is losing.
func _pulse(S: SimState, e, out: Array) -> void:
	_pulse_mid = float(e.x)
	if String(e.text) == "countin":
		var C: Dictionary = cfg.count
		out.append(_shot(String(C.sound), _meet(S), float(C.gain_db), 1.0, int(C.priority), "beam.count", 2))
		return
	var W: Dictionary = cfg.winning
	if advantage(S, int(e.actor), int(e.target), float(e.x)) <= float(W.danger_below):
		var me: int = listener(S, int(e.actor), int(e.target))
		if me >= 0 and me < S.fighters.size():
			var f = S.fighters[me]
			out.append(_shot(String(W.danger.sound), Vector2(f.x, f.y), float(W.danger.gain_db), 1.0, int(W.danger.priority), "beam.danger", 1))


## A caught flick pushes up when it is the listener's and down when it is the rival's. In the count-in a press only hears
## whether it was on the beat, and only a person hears it.
func _surge(S: SimState, e, out: Array) -> void:
	var who: int = int(e.actor)
	if who < 0 or who >= S.fighters.size():
		return
	var f = S.fighters[who]
	var at := Vector2(f.x, f.y)
	if String(e.text) == "countin":
		if not _human(S, who):
			return
		var R: Dictionary = cfg.count.on if int(e.k) > 0 else cfg.count.off
		out.append(_shot(String(R.sound), at, float(R.gain_db), float(R.pitch), int(cfg.count.priority), "beam.count", 2))
		return
	var U: Dictionary = cfg.surge
	var side: Dictionary = U.mine if listener(S, who, int(e.target)) == who else U.theirs
	var db: float = float(side.gain_db) + (float(U.sharp_db) if String(e.text) == "sharp" else 0.0)
	out.append(_shot(String(side.sound), at, db, 1.0, int(U.priority), "beam.surge", 2))


# ---- cues

func _shot(sound: String, p: Vector2, gain_db: float, pitch: float, priority: int, cls: String, cap: int):
	var c = cues.Cue.new()
	c.sound = sound
	c.x = p.x
	c.y = p.y
	c.gain_db = gain_db
	c.pitch = pitch
	c.priority = priority
	c.bus = "Sfx"
	c.cls = cls
	c.cap = cap
	return c


func _loop(sound: String, p: Vector2, gain_db: float, pitch: float, priority: int, cls: String, cap: int, group: String, ttl_ms: int):
	var c = _shot(sound, p, gain_db, pitch, priority, cls, cap)
	c.group = group
	c.ttl_ms = ttl_ms
	return c


func _stop(out: Array, group: String, fade_ms: int) -> void:
	var s = cues.Cue.new()
	s.stop_group = group
	s.fade_ms = fade_ms
	out.append(s)

# ---- the distant impact at a carry-on's end

## A building that gave way, kept for a moment: a part gone (stage 2), a shell (3) or down. A collapse folds the implodes past
## the sim's event cap into its n.
func _note_fall(e, type: String) -> void:
	var C: Dictionary = cfg.distant
	var W: Dictionary = C.weights
	var w: float = 0.0
	var extra: float = 0.0
	if type == "building_fall":
		w = float(W.down)
		extra = maxf(float(e.n) - 1.0, 0.0) * float(W.down)
	else:
		var to: int = int(e.to)
		if to < 2:
			return
		w = float(W.part) if to == 2 else (float(W.shell) if to == 3 else float(W.down))
	var now: int = int(e.tick)
	while not _falls.is_empty() and now - int(_falls[0].t) > int(C.memory_ticks):
		_falls.pop_front()
	_falls.append({"t": now, "b": int(e.b), "x": float(e.x), "w": w, "extra": extra})


func _carry_on(S: SimState, e, out: Array) -> void:
	var C: Dictionary = cfg.get("distant", {})
	if not bool(C.get("enabled", false)):
		return
	var slot: int = int(e.actor)
	var line: Array = [float(e.x), float(e.ux) * float(e.k)]      # where it starts and how far it runs along the planet
	var phase: String = String(e.text)
	if phase == "start":
		_carry[slot] = {"t0": int(e.tick), "lines": [line]}
		return
	var st: Dictionary = _carry.get(slot, {"t0": int(e.tick) - int(C.unseen_ticks), "lines": []})
	st.lines.append(line)
	if phase == "handover":
		_carry[slot] = st
		return
	if phase != "end" and phase != "cut":
		return
	_carry.erase(slot)
	out.append(_distant_cue(S, e, weigh(st)))


## How much a carry-on knocked down: each building on its lines counted once, at the worst it got to while it ran.
func weigh(st: Dictionary) -> float:
	var margin: float = float(cfg.distant.margin)
	var worst: Dictionary = {}
	var sum: float = 0.0
	for f in _falls:
		if int(f.t) < int(st.t0):
			continue
		for L in st.lines:
			var dir: float = 1.0 if float(L[1]) >= 0.0 else -1.0
			var along: float = fposmod(dir * (float(f.x) - float(L[0])) + margin, SimConst.W) - margin
			if along <= absf(float(L[1])) + margin:
				worst[f.b] = maxf(float(worst.get(f.b, 0.0)), float(f.w))
				sum += float(f.extra)
				break
	for b in worst:
		sum += float(worst[b])
	return sum


func _distant_cue(S: SimState, e, weight: float):
	var C: Dictionary = cfg.distant
	var tier: Dictionary = C.tiers[0]
	for t in C.tiers:
		if weight >= float(t.min):
			tier = t
	var ln: float = log(maxf(weight, 1.0))
	var gain: float = float(tier.gain_db) + minf(float(C.gain_db_per_ln) * ln, float(C.gain_db_add_max))
	var pitch: float = clampf(1.0 + float(C.pitch_per_ln) * ln, float(C.pitch_min), 1.0)
	var caption: String = String(C.caption_falls) if weight > 0.0 else String(C.caption)
	var c = cues.make_cue(String(tier.sound), float(e.x1), float(e.y1), gain, pitch, int(C.priority), "Sfx", String(C.cls), int(C.cap), caption, S)
	c.far = {"near": float(C.near), "full": float(C.full), "db": float(C.far_db), "pan": float(C.pan), "skip_on_screen": weight <= 0.0}
	return c
