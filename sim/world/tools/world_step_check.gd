extends "res://sim/world/tools/check_base.gd"
# The match's world made in steps equals the whole one (World, the stepped start: docs/world/stepped-world.md; WorldPlanetWorld.GenJob, SimCore.MatchJob). Ends on "WORLDSTEP: N check(s) failed".
#   godot --headless --path . --script res://sim/world/tools/world_step_check.gd [-- --negative-control]
# For each setup a match is started whole (SimCore.newMatch) and in steps (beginMatch, step until it has started), with another match ticked between steps (it changes the statics a world reads: the sizes, the biome
# columns, the generation): the digest of the world at tick 0 (NetWorld.digest: the ground, the towns, the state hash, the building count) and the state hash after 60 ticks must be the same, and the stepped start must
# really have been in many steps. The negative control takes a different touch-down for the stepped one: every row must differ.

var bad: int = 0
var control: bool = false

const SETUPS: Array = [
	["gen 3, small", {"planet": 7, "touch": 3, "planetGen": 3, "planetSize": "small"}],
	["gen 3, medium", {"planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"}],
	["gen 3, medium, another planet and touch-down", {"planet": 12, "touch": 1, "planetGen": 3, "planetSize": "medium"}],
	["gen 3, medium, four lakes (dug, in twins)", {"planet": 3, "touch": 2, "planetGen": 3, "planetSize": "medium"}],
	["gen 2, medium", {"planet": 3, "touch": 3, "planetGen": 2, "planetSize": "medium"}],
	["gen 1, medium", {"planet": 11, "touch": 3, "planetGen": 1}],
]


func ok(c: bool, what: String) -> void:
	print("  ", "ok  " if c else "FAIL", " ", what)
	if not c:
		bad += 1


func _setup(extra: Dictionary) -> Dictionary:
	var su: Dictionary = {"intro": false, "horde": false, "v2": [true, true], "assists": [[], []]}
	su.merge(extra, true)
	return su


## The state at tick 0 and after 60 ticks.
func _read(S: SimState) -> Array:
	var d0: Dictionary = NetWorld.digest(S)
	for t in range(60):
		SimCore.step(S, [null, null, null, null, null])
	return [d0, str(SimHash.stateHash(S).gameplay)]


func _init() -> void:
	control = OS.get_cmdline_user_args().has("--negative-control")
	for row in SETUPS:
		var su: Dictionary = _setup(row[1])
		# whole
		var A: SimState = SimCore.createSim()
		SimCore.newMatch(A, 11, {"p1": false, "p2": false}, su)
		var ra: Array = _read(A)
		SimCore.dispose(A)
		# stepped, with another match ticking between the steps
		var su2: Dictionary = su.duplicate(true)
		if control:
			su2["touch"] = int(su2.get("touch", 0)) + 1
		var D: SimState = SimCore.createSim()
		SimCore.newMatch(D, 5, {"p1": false, "p2": false}, {"intro": false, "horde": false})   # the other match: the hand-made world, the default size
		var B: SimState = SimCore.createSim()
		var j = SimCore.beginMatch(B, 11, {"p1": false, "p2": false}, su2)
		var steps: int = 0
		var worldSteps: int = 0
		var last: float = 0.0
		var backs: int = 0
		var early: int = 0   # a progress over 0.99 before the match has started
		while true:
			var inWorld: bool = j.pgj != null
			var fin: bool = j.step()
			steps += 1
			worldSteps += 1 if inWorld else 0
			if fin:
				break
			var pr: float = j.progress()
			backs += 1 if pr < last - 0.000001 else 0
			early += 1 if pr > 0.99 else 0
			last = pr
			if steps % 5 == 0:
				SimCore.step(D, [null, null, null, null, null])
		SimCore.dispose(D)
		var rb: Array = _read(B)
		SimCore.dispose(B)
		var same: bool = NetWorld.differs(ra[0], rb[0]) == "" and ra[1] == rb[1] and str(ra[0].get("g", "")) == str(rb[0].get("g", ""))
		if control:
			ok(not same, "%s: a different touch-down makes a different world (the check can see one)" % row[0])
		else:
			ok(same, "%s: stepped equals whole (ground %s, %d buildings, tick 60 %s)" % [row[0], str(ra[0].g).substr(0, 8), int(ra[0].n), str(ra[1]).substr(0, 8)])
			ok(worldSteps >= 5 or int(su.get("planetGen", 0)) < 2, "%s: the world came in %d steps (%d in all)" % [row[0], worldSteps, steps])
			ok(backs == 0 and early == 0 and last > 0.5, "%s: the bar never goes back, stays under 1 until the start, and has passed half when the pieces after the world begin (%d back, %d early, last %.2f)" % [row[0], backs, early, last])
	print("WORLDSTEP: %d check(s) failed" % bad)
	end_check(1 if bad > 0 else 0)
