class_name RenderFrameParts
extends RefCounted
## Where a frame's time goes, by the machine's own clock: for a tool alone (ground_gap_check's row 17). Off, a place that asks costs one look at the switch.
##   var t: int = RenderFrameParts.start()
##   ...
##   t = RenderFrameParts.lap("what that was", t)

static var on: bool = false
static var us: Dictionary = {}   # what -> its time since the tool last cleared it


static func start() -> int:
	return Time.get_ticks_usec() if on else 0


static func lap(what: String, t0: int) -> int:
	if not on:
		return 0
	var t: int = Time.get_ticks_usec()
	us[what] = int(us.get(what, 0)) + t - t0
	return t
