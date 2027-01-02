extends RefCounted
## The second at the start (docs/rendering/ground-at-the-start.md; data/render/still-ground.json startSecond): the load goes on for up to a second with the tiles the opening's picture asks for first, so the fight doesn't begin on
## ground that has only just been begun. It's a step of the match's build (main.gd _match_built_steps): the match stands at its first tick, and nothing of it is written.
##   It stops when the second is over by the clock on the wall, or when nothing is wanted any more. A slow machine gets fewer tiles, never a longer wait: no step is begun that may not end in time.

const LIMIT_US: int = 1000000        # the wait, at most (signed: more is the owner's to decide)
const LIMIT_STEADY_US: int = 519480  # ... on a capture's work clock: what the development machine gets done in it, a point at 77 us where that clock counts TILE_STEADY_NODE_US (as qa/still-ground.gd's --sg-real)
const STEP_US: int = 14000           # the ground's work in one step (two or so fit into a frame of the load, RenderLook.BOOT_STEP_MS)
const STILL: int = 3                 # so many looks in a row with next to nothing to do, in each picture: nothing is wanted any more

static var on: bool = false
static var told: Dictionary = {}     # for tools: the last start's {tiles, us, wall_ms, steps, clock, why}
static var limit_us: int = 0         # tests only: another limit (0: the ones above)
static var drag_us: int = 0          # tests only: each step held up so long, for a slow machine

var _from: int = -1
var _wall: int = 0
var _longest: int = 0
var _idle: int = 0
var _steps: int = 0
var _had: Dictionary = {}


## One look at the opening's picture with the ground's work after it, the pictures in turn. True: done.
func step(panes: Array, host: SimHost) -> bool:
	if not on:
		return true
	var who: Array = panes.filter(func(p) -> bool: return p._tiles != null and p._tiles.field != null)
	if who.is_empty():
		return true
	var now: int = RenderTileField.clock_us()
	if _from < 0:
		_from = now
		_wall = Time.get_ticks_usec()
		_had = _whole(who)
	var most: int = limit_us if limit_us > 0 else (LIMIT_STEADY_US if RenderTileField.steady_fill else LIMIT_US)
	var left: int = most - (now - _from)
	if left <= _longest or _idle >= STILL * who.size():
		var n: int = 0
		for k in _whole(who):
			n += 0 if _had.has(k) else 1
		told = {"tiles": n, "us": now - _from, "wall_ms": float(Time.get_ticks_usec() - _wall) / 1000.0, "steps": _steps, "clock": "the work clock (a capture's: the wall says nothing)" if RenderTileField.steady_fill else "the wall", "why": "nothing more is wanted" if _idle >= STILL * who.size() else "the time is up"}
		return true
	var tg: RenderTileGround = who[_steps % who.size()]._tiles
	var slice: int = mini(STEP_US, left)
	_idle = _idle + 1 if 2 * tg.at_load(host, slice) < slice else 0
	if drag_us > 0:
		OS.delay_usec(drag_us)
	_steps += 1
	_longest = maxi(_longest, RenderTileField.clock_us() - now)
	return false


## The tiles that are made whole, by picture.
static func _whole(who: Array) -> Dictionary:
	var out: Dictionary = {}
	for i in range(who.size()):
		var f: RenderTileField = who[i]._tiles.field
		for k in f._layer:
			if not f._drafts.has(k):
				out[[i, k]] = true
	return out
