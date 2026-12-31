class_name VfxGround
extends RefCounted
## The drawn ground's height for the effects: asked of the view once per place, then reused for KEEP ticks. Dropped where a
## dig or slide is reported. Reads only.

const KEEP: int = 30                # ticks; a change with no event is seen within this
const NEAR: float = 400.0           # units each side of a reported dig
const CAP: int = 3000               # places a view; past it the view's store starts again
const DIGS: Array = ["crater", "slide", "skim", "scorch", "building_fall"]

static var off: bool = false        # the control: every ask goes to the view
static var asked: int = 0
static var reused: int = 0
static var short: bool = false
static var serial: int = 0          # digs reported so far
static var _dug_at: Dictionary = {} # 64 units of the line -> the serial of the last dig there
static var _now: Dictionary = {}    # view -> Vector2i(tick, places asked in it)
static var _by: Dictionary = {}     # view and match -> {place -> Vector2(height, tick)}


static func height(S: SimState, pane: Object, x: float, z: float, keep: int = KEEP, most: int = 0) -> float:
	var who := Vector2i(int(pane.get_instance_id()), int(S.get_instance_id()))
	if not _by.has(who):
		if _by.size() >= 8:
			_by.clear()
		_by[who] = {}
	var store: Dictionary = _by[who]
	var at := Vector2i(int(floorf(SimWrap.wrap(x) / 4.0)), int(floorf(z / 8.0)))
	if not off and store.has(at):
		var v: Vector2 = store[at]
		var age: int = S.tick - int(v.y)
		if age >= 0 and age < keep:
			reused += 1
			return v.x
	if most > 0 and spent(pane, S.tick) >= most:
		short = true      # the caller shows only what it has read, and goes on next picture
		return 0.0
	var h: float = pane.ground_drawn(S, x, z)
	asked += 1
	var pid: int = int(pane.get_instance_id())
	_now[pid] = Vector2i(S.tick, spent(pane, S.tick) + 1)
	if store.size() >= CAP:
		store.clear()
	store[at] = Vector2(h, float(S.tick))
	return h


## This tick's events: places near a dig are asked again.
static func dug(events: Array) -> void:
	for e in events:
		if not DIGS.has(String(e.type)):
			continue
		var ex: float = float(e.x)
		var r = e.get("r")
		var reach: float = maxf(NEAR, float(r) * 1.5) if r != null else NEAR
		serial += 1
		var n: int = int(ceilf(reach / 64.0))
		for i in range(-n, n + 1):
			_dug_at[int(floorf(SimWrap.wrap(ex + i * 64.0) / 64.0))] = serial
		for store: Dictionary in _by.values():
			for at: Vector2i in store.keys():
				if absf(SimWrap.sdx(ex, at.x * 4.0 + 2.0)) < reach:
					store.erase(at)


## One budget a view and tick for asks that can wait: is the view under `most` new places?
static func room(pane: Object, tick: int, most: int) -> bool:
	return spent(pane, tick) < most


## Has a dig been reported at x since `since` (a value of `serial`)?
static func touched(x: float, since: int) -> bool:
	return int(_dug_at.get(int(floorf(SimWrap.wrap(x) / 64.0)), 0)) > since


## New places asked of this view in this tick.
static func spent(pane: Object, tick: int) -> int:
	if pane == null:
		return 0
	var v: Vector2i = _now.get(pane.get_instance_id(), Vector2i(-1, 0))
	return v.y if v.x == tick else 0
