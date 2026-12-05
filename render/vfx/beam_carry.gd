class_name VfxBeamCarry
extends RefCounted
## A trial beam's carry-on, seen (Game Design, beam-physics section 6 item 6: once its front has stopped at the ground or its reach, the beam's carve runs on along the line; most of the trial's falls come from it,
## so the beam's energy is drawn running there and ending on a burst). The sim says when (the "carry_on" cue: start, handover, end, cut); while it runs, how far it has got is read from the beam as the carve reads
## it (DirBeam._carryAt, a pure read). This holds one line per fighter: the head runs out at the carve's pace, the burst goes where it ends or is cut, and then the tail runs after it into the burst, so the
## energy leaves by travelling: nothing fades on its own (its strength is the beam's, as the rest of it). carry_view.gd draws it with the beam's own layers; shots.gd gives the burst.
## Presentation only: reads the sim and the events, writes nothing of it, draws no random number.

class Line:
	var actor: int = 0
	var who = null
	var b = null                # the sim's beam (kept by reference; it may have left S.beams)
	var slot: int = 0           # its place among the beams, for the same seed as the beam it carries on from
	var x: float = 0.0          # where the line starts: where the front, or a stream's newer segment, stopped
	var y: float = 0.0
	var ux: float = 1.0
	var uy: float = 0.0
	var length: float = 0.0     # to its far end
	var at: float = 0.0         # how far the head has got
	var tail: float = 0.0       # how far the tail has run after it (once it has ended)
	var half: float = 0.0       # the drawn half-width: the beam's
	var phase: float = 0.0      # how far along the beam the line starts, so the pattern carries over
	var z0: float = 0.0         # depth at the start, and per unit along
	var zs: float = 0.0
	var done_t: float = -1.0    # the sim time the head arrived or was cut; below 0 while it runs


static var _joined: Dictionary = {}     # fighter instance id: its beam's front end is square, a carry-on goes on from it
var lines: Array = []
var bursts: Array = []                  # this tick's: [x, y, z, half, fighter]


## Whether f's beam has a carry-on going on from its front end (beam_look.gd squares that end, so the two meet as one beam).
static func is_joined(f) -> bool:
	return f != null and f is Object and _joined.has(f.get_instance_id())


func reset() -> void:
	lines.clear()
	bursts.clear()
	_joined.clear()


func line_of(actor: int) -> Line:
	for l in lines:
		if l.actor == actor:
			return l
	return null


func step(S: SimState, events: Array) -> void:
	bursts.clear()
	for e in events:
		if e.type == "cue" and String(e.kind) == "carry_on":
			_cue(S, e)
	for i in range(lines.size() - 1, -1, -1):
		var l: Line = lines[i]
		var live: bool = l.b != null and S.beams.has(l.b)
		if l.done_t < 0.0:
			if live:
				var c: Array = DirBeam._carryAt(S, l.b, SimConst.DT)
				if not c.is_empty():
					_take(l, float(c[0]), float(c[1]), float(c[2]), float(c[3]))
					l.length = float(c[4])
					l.at = l.length * float(c[6])
			else:
				_finish(S, l)          # a stop that sent no cue (two against two): it ends where it got to
		if l.done_t >= 0.0:
			var u: float = clampf((S.T - l.done_t) / SimBeamSeg.PACE, 0.0, 1.0)
			l.tail = l.at * u
			if u >= 1.0 or not live:
				lines.remove_at(i)     # the beam's own end takes what is left with it (its strength is nothing by then)
	_joined.clear()
	for l in lines:
		if l.done_t < 0.0 and l.who != null:
			_joined[l.who.get_instance_id()] = true


func _cue(S: SimState, e) -> void:
	var actor: int = int(e.actor)
	var phase: String = String(e.text)
	var l: Line = line_of(actor)
	if phase == "start":
		var b = null
		var slot: int = 0
		for i in range(S.beams.size()):
			var cb = S.beams[i]
			if actor >= 0 and actor < S.fighters.size() and cb.A == S.fighters[actor] and float(cb.sv) > 0.0:
				b = cb
				slot = i
		if b == null:
			return
		if l != null:
			lines.erase(l)
		l = Line.new()
		l.actor = actor
		l.who = b.A
		l.b = b
		l.slot = slot
		l.half = VfxBeamWidth.edge_of(float(e.w))
		_take(l, float(e.x), float(e.y), float(e.ux), float(e.uy))
		l.length = float(e.k)
		lines.append(l)
		return
	if l == null or l.done_t >= 0.0:
		return
	_take(l, float(e.x), float(e.y), float(e.ux), float(e.uy))
	if phase == "handover":
		l.length = float(e.k)
		l.at = minf(l.at, l.length)
	elif phase == "end" or phase == "cut":
		l.length = float(e.k)
		l.at = float(e.k)
		_finish(S, l)


func _take(l: Line, x: float, y: float, ux: float, uy: float) -> void:
	l.x = SimWrap.wrap(x)
	l.y = y
	l.ux = ux
	l.uy = uy
	var b = l.b
	if b == null:
		return
	l.phase = Vector2(SimWrap.sdx(b.ox, l.x), l.y - b.oy).length()
	if b.segOn:
		l.z0 = float(b.oz)
		l.zs = 0.0
	else:
		l.z0 = float(b.oz) + float(b.zs) * l.phase
		l.zs = float(b.zs)


func _finish(S: SimState, l: Line) -> void:
	l.done_t = S.T
	bursts.append([SimWrap.wrap(l.x + l.ux * l.at), l.y + l.uy * l.at, l.z0 + l.zs * l.at, l.half, l.who])
