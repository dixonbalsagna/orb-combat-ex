class_name VfxBeamWidth
extends RefCounted
## How wide a beam of the trial is drawn (Game Design, docs/design/beam-physics.md "A beam's width reads its stage, drawn to its hit"): its outer edge stands where its hit ends, so a body seen touching the
## edge is hit and a body seen clear of it never is. The sim hits a body whose centre is within the beam's hit half-width plus `bodyR` of the line, so
##   drawn half-width = hit half-width + (beamPlays.space.bodyR - the drawn body's radius, data/vfx/clash.json trial.body_r)
## all three read from data (45 + 25 x (stage - 1), 40 and 34 today: 51, 101 and 176 at stages 1, 3 and 6). Neither the tier nor the fighter changes it: his flavour shapes the core inside (beam_look.gd).
## In a struggle each beam is drawn at the stage it counts (a fire-back counts the higher of its own and its rival's: power.fireBackMatches), swelling from its own over the count-in, never narrowing, and the struggle's push stays on top.
## A half-width of -1 means "not a beam of the trial": it keeps the old look. Presentation only: it reads the sim and writes nothing; no random number.

static var _held: Dictionary = {}      # beam instance id -> [from, to, t0]: the ease when a lit beam's width changes


## The drawn half-width for a hit half-width.
static func edge_of(hit_half: float) -> float:
	return hit_half + float(DirBeamSpace.cfg().get("bodyR", 0.0)) - VfxStruggleTrial.p("body_r")


## The drawn half-width of a stage's beam.
static func stage_edge(stage: int) -> float:
	return edge_of(DirBeamSpace.half(stage))


## Whether b is a beam of the trial: one that is a thing in space, with a hit of its own.
static func on(b) -> bool:
	return b != null and float(b.hw) > 0.0      # a beam running on through its loser has no speed of its own (sv 0)


## The half-width beam b is drawn at now (t: the sim's clock of its fight), or -1. A change while it is lit is reached within `edge.ease_ticks` ticks.
static func half(b, t: float) -> float:
	if not on(b):
		return -1.0
	var want: float = edge_of(float(b.hw))
	var id: int = b.get_instance_id()
	var r = _held.get(id)
	if r == null:
		if _held.size() > 31:
			_held.clear()
		_held[id] = [want, want, t]
		return want
	if float(r[1]) != want:
		r = [_at(r, t - SimConst.DT), want, t - SimConst.DT]   # the change was made this tick: the first step of the ease is already due
		_held[id] = r
	return _at(r, t)


static func _at(r: Array, t: float) -> float:
	var u: float = clampf((t - float(r[2])) / (maxf(VfxBeamLook.edge("ease_ticks"), 1.0) * SimConst.DT), 0.0, 1.0)
	return lerpf(float(r[0]), float(r[1]), u * u * (3.0 - 2.0 * u))


## The beam of fighter f that the struggle holds, or null.
static func _held_beam(S: SimState, f):
	for b in S.beams:
		if b.A == f and b.get("clashing") == true:
			return b
	return null


## Side `side` (0 c.A, 1 c.D) of a struggle between two beams of the trial: its half-width before the push, or -1 for any other struggle. t: the sim's clock.
static func clash_half(S: SimState, c, side: int, t: float) -> float:
	if c == null:
		return -1.0
	var b = _held_beam(S, c.A if side == 0 else c.D)
	if not on(b):
		return -1.0
	var own: float = edge_of(float(b.hw))
	if side == 0:
		return own      # A's beam was out first: it counts its own stage
	var bs: Dictionary = VfxStruggleTrial._trial_struggle()
	var pw = bs.get("power", null)
	if not (pw is Dictionary and bool(pw.get("fireBackMatches", false)) and DirBeamSpace.firedBack(c.D)):
		return own
	var first = _held_beam(S, c.A)
	if not on(first):
		return own
	# a fire-back counts the higher of its own stage and its rival's (Game Design, 2026-11-30): it only ever swells, to that width, over the count-in
	var ticks: float = float(bs.get("countIn", 0)) * float(bs.get("pulseTicks", 30))
	var u: float = 1.0 if ticks <= 0.0 else clampf((t - float(c.t0)) / (ticks * SimConst.DT), 0.0, 1.0)
	return lerpf(own, maxf(own, edge_of(float(first.hw))), u * u * (3.0 - 2.0 * u))
