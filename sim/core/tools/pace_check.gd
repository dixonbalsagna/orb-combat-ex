extends SceneTree
## The pack's attack speed, one choice a match (SimHorde.paceOf; docs/combat/game-speed.md): godot --headless --path . --script res://sim/core/tools/pace_check.gd
## - each set of horde.json pace.sets stands in for the file's gaps, wind-ups, blows and shortest wind-up from behind, and nothing else; the file's own data is untouched
## - a match with no "pace", with "today" or with a name the file has no set for is the same match to the bit, and plays the file's wind-ups
## - a match with a set plays that set's wind-ups, and differs
## - two matches at the two speeds, stepped in turn in one process, are each the match they are alone
## - a snapshot taken mid-match and put back plays the same ticks again, at its own speed
## --negative-control takes the speed off every step, and the rows have to see it.

const TICKS: int = 1500
var fails: int = 0
var checks: int = 0
var neg: bool = false


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print(("seen  " if neg else "FAIL  ") + what)


func _new(pace) -> SimState:
	var su: Dictionary = {"horde": true, "intro": false, "aiLevel": "medium"}
	if pace != null:
		su["pace"] = pace
	var S := SimCore.createSim()
	SimCore.newMatch(S, 9, {"p1": false, "p2": true}, su)
	return S


## One step; out: each wind-up as it starts, [kind, steps to its blow].
func _step(S: SimState, out: Array) -> void:
	var was: Array = []
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		was.append(S.fighters[k].hd.phase)
	if neg:
		S.pace = ""
	SimCore.step(S)
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var h = S.fighters[k].hd
		if h.phase == 3 and was[k - SimHorde.seats] != 3:
			out.append([h.kind, h.at - S.tick])
	S.out.fx.clear()
	S.out.feed.clear()


func _play(pace) -> Array:
	var S := _new(pace)
	var ups: Array = []
	for t in range(TICKS):
		_step(S, ups)
	var h: String = SimHash.stateHash(S).gameplay
	SimCore.dispose(S)
	return [h, ups]


## Every wind-up lasts its kind's own at least (longer from behind), within the step it is read in.
func _least(ups: Array, want: Dictionary) -> bool:
	for u in ups:
		if u[1] < int(want[SimHorde.KINDS[u[0]]]) - 1:
			return false
	return not ups.is_empty()


func _init() -> void:
	SimInputData.load_and_apply()
	neg = OS.get_cmdline_user_args().has("--negative-control")
	var base: Dictionary = SimHorde.data()
	var text: String = JSON.stringify(base)
	var sets: Dictionary = base.pace.sets
	ok(not sets.is_empty(), "the file has a set")
	var own: Dictionary = {}
	for k in SimHorde.KINDS.slice(1):
		own[k] = base.pack[k].blow.windup
	for n in sets:
		SimHorde.paceNow = n
		var d: Dictionary = SimHorde.data()
		var same: bool = d.play.gapTicks == sets[n].gapTicks and d.play.behindWindupMin == sets[n].behindWindupMin
		for k in own:
			same = same and d.pack[k].blow.windup == sets[n].windup[k] and d.pack[k].blow.damage == sets[n].damage[k] and SimHorde.packCfg(SimHorde.KINDS.find(k)).blow.windup == sets[n].windup[k]
		ok(same, "%s: its numbers stand in for the file's" % n)
		var back: Dictionary = d.duplicate(true)
		back.play.gapTicks = base.play.gapTicks
		back.play.behindWindupMin = base.play.behindWindupMin
		for k in own:
			back.pack[k].blow.windup = base.pack[k].blow.windup
			back.pack[k].blow.damage = base.pack[k].blow.damage
		ok(JSON.stringify(back) == text, "%s: nothing else changes" % n)
	SimHorde.paceNow = ""
	ok(JSON.stringify(SimHorde.data()) == text, "the file's own data is untouched")
	var a: Array = _play(null)
	ok(_least(a[1], own), "no pace: the file's wind-ups (%d of them)" % a[1].size())
	ok(_play("today")[0] == a[0] and _play("no such set")[0] == a[0], "\"today\" and a name with no set: the same match to the bit")
	for n in sets:
		var b: Array = _play(n)
		ok(b[0] != a[0] and _least(b[1], sets[n].windup), "%s: its own wind-ups (%d of them)" % [n, b[1].size()])
		print("  %s: %d wind-ups at a player who stands still for %d steps; the file's own speed: %d" % [n, b[1].size(), TICKS, a[1].size()])
		var P := _new(null)
		var Q := _new(n)
		var none: Array = []
		for t in range(TICKS):
			_step(P, none)
			_step(Q, none)
		ok(SimHash.stateHash(P).gameplay == a[0] and SimHash.stateHash(Q).gameplay == b[0], "%s: two matches at two speeds, stepped in turn, are each the match they are alone" % n)
		var snap = NetSnapshot.take(Q)
		var first: Array = []
		for r in range(2):
			for t in range(300):
				_step(Q, none)
				if r == 0:
					_step(P, none)
			first.append(SimHash.stateHash(Q).gameplay)
			NetSnapshot.restore(Q, snap)
		ok(first[0] == first[1] and Q.pace == n, "%s: a snapshot put back plays the same 300 steps again" % n)
		SimCore.dispose(P)
		SimCore.dispose(Q)
	if neg:
		print("negative control: %d of %d rows saw the unbound speed: %s" % [fails, checks, "ok" if fails > 0 else "NOT SEEN"])
		quit(0 if fails > 0 else 1)
		return
	print("PACE CHECK: %d failed" % fails)
	quit(1 if fails > 0 else 0)
