class_name VfxStruggleTrial
extends RefCounted
## The look of the beam trial (combat directive section 1; Encounter's beam-in-space park, switch beamPlays.space.enabled; docs/vfx/beam-trial-look.md). Orb has to SEE who is winning and why, with nothing but the energy:
##   the knot      where the two beams meet, a compact two-colour body that IS the meter: it stands where the sim's point is, the winner's colour takes more of it and it leans toward the loser
##   the pulses    one bead of the fighter's own energy leaves each hand and runs down his beam, arriving at the knot ON the pulse; the next leaves as it arrives. It is read by its motion, never by a change of light
##   the push      while a fighter holds his stick toward his rival, short strokes of energy run along his beam into the knot; let go and they stop
##   the press     a push on the beat (or, in the count-in, a press on time) knocks the knot: it swells for an instant and settles
##   the slide     where the sim starts the struggle away from where the fronts met (Game Design N1: `clash.easeToStart` "countIn"), the knot is drawn where they met and slides to the sim's point over the count-in
##   inside        while a body stands in a beam, energy is torn off it every tick and carried on down the beam (a guard splits it above and below): as much as it is hurting, no number, nothing drawn on him
## Only for a struggle between two beams in space (their `clashing` is set) and for the trial's own cues; every other struggle keeps today's look. Presentation only: it reads the clash, the cues and the two players' sticks, draws no random
## number and writes nothing of the sim. Numbers: data/vfx/clash.json `trial`.

const DEFAULTS: Dictionary = {
	"pop_close": 0.34, "swell_close": 0.9, "pop_surge": 0.34, "pop_countin": 0.18, "pop_arrive": 0.09, "pop_s": 0.22, "knot_k": 1.35, "knot_edge_k": 1.15, "knot_min_px": 30.0, "bead_k": 0.82, "bead_len": 1.9, "hand_gap": 62.0,
	"dash_gap": 330.0, "dash_speed": 620.0, "dash_len": 130.0, "dash_k": 0.6, "hold_ease_s": 0.12, "lean_k": 1.0,
	"quiet_ticks": 60.0, "quiet_ramp": 12.0, "quiet_a": 0.65, "quiet_lift": 0.7,
	"spray_n": 5.0, "spray_n_calm": 4.0, "spray_speed": 950.0, "spray_len": 64.0, "spray_life": 0.28, "touch_n": 18.0, "body_r": 34.0, "body_mid": 36.0, "full_amount": 2.0, "met_in": 0.08,
}

var active: bool = false           # a beam-in-space struggle is on
var rel: float = 0.0               # ticks since it started, on the pulses' own count
var pt: int = 30                   # ticks between two pulses
var pulses: int = 8
var countin: int = 2
var met: float = -1.0              # where the fronts met, 0 at A's hands to 1 at D's (the beam_meet cue), or -1
var slides: bool = false           # the data says the knot slides from there to the sim's point over the count-in
var closed: String = ""            # pushing has closed (the cue beam_close): "win" the point runs, "even" it stands and swells till it goes off
var _close: Array = [0.0, 0.0]     # ... and who still pushes in the picture: the winner; nobody's stick is read any more
var hold: Array = [0.0, 0.0]       # eased, 0 to 1: side 0 (A) and side 1 (D) is pushing
var flow: Array = [0.0, 0.0]       # world units each side's strokes have travelled (they keep their places when he lets go)
var pop: float = 0.0               # the knot's knock, 0 and up, decaying
var made: Dictionary = {}          # counters, for the checks and the debug feed

var _off: float = 0.0              # S.T's tick count against the sim's own, from the pulse cues
var _want: Array = [0.0, 0.0]
var _A = null
var _D = null
var _arrived: int = 0
var _n: int = 0                    # ticks stepped, for the spray's pattern


static func p(key: String) -> float:
	VfxClashLook.warm()
	var g = VfxClashLook._data.get("trial")
	if g is Dictionary and g.has(key):
		return float(g[key])
	return float(DEFAULTS[key])


func reset() -> void:
	_end()
	made = {}
	_n = 0


func _end() -> void:
	active = false
	rel = 0.0
	hold = [0.0, 0.0]
	flow = [0.0, 0.0]
	_want = [0.0, 0.0]
	pop = 0.0
	_off = 0.0
	_arrived = 0
	closed = ""
	_close = [0.0, 0.0]
	met = -1.0
	slides = false
	_A = null
	_D = null


## Whether the clash is one of two beams in space: the sim marks both beams `clashing` when their fronts meet (a struggle of any other kind has no such beam).
static func space_clash(S: SimState) -> bool:
	if S.game.clash == null:
		return false
	for b in S.beams:
		if b.get("clashing") == true:
			return true
	return false


static func _trial_struggle() -> Dictionary:
	var out: Dictionary = DirInterrupt.data().get("beamStruggle", {}).duplicate()
	var sp: Dictionary = DirInterrupt.data().get("beamPlays", {}).get("space", {})
	for k in sp.get("struggle", {}).keys():
		out[k] = sp["struggle"][k]
	return out


var no_spray: bool = false      # Reduce flashing (the hub sets it): no splinters are thrown off a body in a beam, at the touch or after it (RL-529)

## Every tick the hub draws (dt: the tick's seconds; calm: Reduce flashing or Reduced motion; debris: the effects pool, null in a tool with none).
func step(S: SimState, events: Array, calm: bool, dt: float = 1.0 / 60.0, debris: VfxDebris = null) -> void:
	_n += 1
	for e in events:
		if String(e.type) != "cue":
			continue
		match String(e.kind):
			"beam_inside":
				_inside(S, e, calm, debris, false)
			"beam_touch":
				_inside(S, e, calm, debris, true)
	var c = S.game.clash
	if c == null or float(c.mid) < 0.0 or not space_clash(S):
		if active:
			_end()
		return
	if not active or c.A != _A or c.D != _D:
		_end()
		active = true
		_A = c.A
		_D = c.D
		var bs: Dictionary = _trial_struggle()
		pt = maxi(1, int(bs.get("pulseTicks", 30)))
		pulses = int(bs.get("pulses", 8))
		countin = int(bs.get("countIn", 0))
		slides = String(DirInterrupt.data().get("beamPlays", {}).get("space", {}).get("clash", {}).get("easeToStart", "")) == "countIn" and countin > 0
		made["struggle"] = int(made.get("struggle", 0)) + 1
	rel = (S.T - float(c.t0)) / SimConst.DT + _off
	if absf(rel - roundf(rel)) < 0.01:
		rel = roundf(rel)      # a sum of ticks lands on its tick, not a hair under it
	for e in events:
		if String(e.type) != "cue":
			continue
		match String(e.kind):
			"beam_meet":
				if String(e.text).is_valid_int():      # the cue says where the fronts met, in hundredths; the knot is never drawn inside a fighter
					met = clampf(float(String(e.text).to_int()) / 100.0, p("met_in"), 1.0 - p("met_in"))
			"beam_pulse":
				var k: int = int(float(VfxHub._g(e, "k", 0.0)))
				if k > 0:
					var off: float = float(k * pt) - (S.T - float(c.t0)) / SimConst.DT
					_off = off if absf(off) < float(pt) * 0.5 else _off
					rel = float(k * pt)
					_want = [0.0, 0.0]      # the sim says anew who holds, right after this
			"struggle_hold":
				var side: int = _side(S, int(e.actor))
				if side >= 0:
					_want[side] = 1.0
					if String(e.text) == "both":
						_want[1 - side] = 1.0
					made["hold"] = int(made.get("hold", 0)) + 1
			"beam_close":
				closed = String(e.text)
				_want = [0.0, 0.0]
				_close = [0.0, 0.0]
				if closed == "win" and _side(S, int(e.actor)) >= 0:
					_close[_side(S, int(e.actor))] = 1.0
				pop = maxf(pop, p("pop_close"))
				made["close"] = int(made.get("close", 0)) + 1
			"beam_surge":
				if _side(S, int(e.actor)) >= 0:
					var counting: bool = String(e.text) == "countin"
					if counting and int(float(VfxHub._g(e, "k", 0.0))) <= 0:
						made["countin_off"] = int(made.get("countin_off", 0)) + 1
					else:
						pop = maxf(pop, p("pop_countin") if counting else p("pop_surge"))
						made["countin_on" if counting else "surge"] = int(made.get("countin_on" if counting else "surge", 0)) + 1
	# a bead arrives: the knot gives a little, whoever pressed
	var at: int = int(floor(rel / float(pt) + 0.001))
	if at > _arrived and at <= pulses:
		_arrived = at
		pop = maxf(pop, p("pop_arrive"))
	pop = maxf(0.0, pop - dt / maxf(p("pop_s"), 0.02) * maxf(pop, 0.08)) if closed != "even" else pop + (p("swell_close") - pop) * (1.0 - exp(-dt / 0.06))
	var ease: float = 1.0 - exp(-dt / maxf(p("hold_ease_s"), 0.02))
	for side in range(2):
		var f = _A if side == 0 else _D
		var want: float = _want[side]
		if closed != "":
			want = float(_close[side])
		elif f.ai == null and f.input != null:
			want = 1.0 if (f.input.rsHeld and DirStick.relative(S, f, int(f.input.rsDir)) == DirStick.TOWARD) else 0.0      # a player's own stick is read at once: he sees his push the instant he makes it
		hold[side] += (want - float(hold[side])) * ease
		flow[side] += p("dash_speed") * dt * float(hold[side])


func _side(S: SimState, slot: int) -> int:
	if slot < 0 or slot >= S.fighters.size():
		return -1
	if S.fighters[slot] == _A:
		return 0
	if S.fighters[slot] == _D:
		return 1
	return -1


## Where the meeting point is drawn, given the sim's own (`mid`, 0 at A's hands to 1 at D's). Over the count-in it slides from where the fronts met, eased at both ends, while the sim holds the point still; after it, and in any
## struggle without the slide, it is the sim's point. Rendering's beam view asks this once a frame, so the beams, the knot and the head effects move as one.
func drawn_mid(mid: float) -> float:
	if not active or not slides or met < 0.0:
		return mid
	var u: float = clampf(rel / float(countin * pt), 0.0, 1.0)
	return lerpf(met, mid, u * u * (3.0 - 2.0 * u))


## How quiet the beads and strokes are drawn, 1 to 0: only under Reduce flashing (no_spray is that option), for quiet_ticks from the meeting, then back over quiet_ramp. In that second the split closes and
## both beams are new on the screen, and dark-rimmed marks running along them put the second over the flash limit (RL-529).
func quiet_k() -> float:
	if not no_spray or not active:
		return 0.0
	return clampf((p("quiet_ticks") + p("quiet_ramp") - rel) / maxf(p("quiet_ramp"), 1.0), 0.0, 1.0)


## How far a side's bead has come, 0 at the hand to 1 at the knot, or -1 with none on its way (the struggle's last pulse has landed).
func bead_u() -> float:
	if not active or rel < 0.0 or rel >= float(pulses * pt):
		return -1.0
	return fmod(rel, float(pt)) / float(pt)


## The pulse the bead is carrying, 1 to `pulses` (the first `countin` of them teach).
func pulse_k() -> int:
	return clampi(int(floor(rel / float(pt))) + 1, 1, pulses)


# --------------------------------------------------------------------------------------------------- inside a beam

## Energy torn off a body in a beam: slivers in the beam's colour leave its far side and run on down the beam; a guard splits them above and below. `touch` is the front's blow (one burst).
func _inside(S: SimState, e, calm: bool, debris, touch: bool) -> void:
	var slot: int = int(e.actor)
	if no_spray or debris == null or slot < 0 or slot >= S.fighters.size():
		return
	var f = S.fighters[slot]
	var beam = null
	for b in S.beams:
		if b.A != f and float(b.get("sv") if b.get("sv") != null else 0.0) > 0.0:
			beam = b
			break
	if beam == null:
		return
	var u := Vector2(float(beam.ux), float(beam.uy)).normalized()
	var side := Vector2(-u.y, u.x)
	var guard: bool = String(e.text) == "guard"
	var col: Color = VfxAura.lane_color(String(beam.col))
	var light: Color = col.lerp(Color(0.82, 0.86, 0.9), 0.45)
	var n: int = int(p("touch_n") if touch else p("spray_n_calm" if calm else "spray_n"))
	var heavy: float = 1.0
	if not touch:
		heavy = clampf(float(VfxHub._g(e, "amount", 0.0)) / maxf(p("full_amount"), 0.001), 0.5, 1.0)      # as much as it hurts
		n = maxi(1, int(round(float(n) * heavy)))
	var R: float = p("body_r")
	var cx: float = f.x
	var cy: float = f.y + p("body_mid")
	for i in range(n):
		var r1: float = _hash(_n * 17 + slot * 131 + i * 7)
		var r2: float = _hash(_n * 29 + slot * 211 + i * 13 + 5)
		var across: float = (r1 * 2.0 - 1.0) * R
		var dir: Vector2 = u
		if guard:
			across = signf(r1 - 0.5) * R * (0.7 + 0.3 * r2)
			dir = (u + side * signf(r1 - 0.5) * 0.75).normalized()
		else:
			dir = (u + side * (across / R) * 0.35).normalized()
		var at: Vector2 = Vector2(cx, cy) + u * (R * (0.55 + 0.5 * r2)) + side * across      # from his far side, so nothing lies over him
		var sp: float = p("spray_speed") * (0.7 + 0.6 * r2) * (1.25 if touch else 1.0)
		debris.fleck(VfxDebris.SPLINTER, at.x, at.y, float(f.z) - 6.0, dir.x * sp, dir.y * sp, p("spray_len") * (0.7 + 0.6 * r1) * (1.35 if touch else 1.0), p("spray_life") * (0.8 + 0.4 * r2), light, col, 0, 0.0, 0.05, 0.0, r1 - 0.5)
	made["touch" if touch else "inside"] = int(made.get("touch" if touch else "inside", 0)) + 1
	made["slivers"] = int(made.get("slivers", 0)) + n


static func _hash(k: int) -> float:
	return fposmod(sin(float(k) * 12.9898) * 43758.5453, 1.0)
