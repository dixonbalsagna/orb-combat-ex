extends SceneTree
## Trees found by place (SimState.treesNear) against a walk of every tree, the old way (SimState.treeWalkAll): one computer
## fight both ways, with craters and area blows put down by hand at trees on the way, the state hashed every 60 ticks and
## every fire and debris event in order; and once more with a rollback in the middle.
const TICKS: int = 3600
var fails: int = 0


func _ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		fails += 1


## The first live tree from a place in the list that follows from `at` (the same in every run), or null.
func _pick(S: SimState, at: int):
	var n: int = S.trees.size()
	for q in range(n):
		var t = S.trees[(at * 31 + 977 + q) % n]
		if t.alive:
			return t
	return null


## A crater at one tree and an area blow at another, between ticks.
func _hand(S: SimState, t: int) -> void:
	if t % 90 != 0:
		return
	var a = _pick(S, t)
	if a != null:
		WorldCrater.dig(S, a.x, 6.0, S.fighters[0], "impact")
	var b = _pick(S, t + 45)
	if b != null:
		WorldStructures.damageArea(S, b.x, WorldTerrain.groundY(S, b.x) + 20.0, 600.0, 10.0, S.fighters[1])


func _fight(walk: bool, back: bool) -> Dictionary:
	SimState.treeWalkAll = walk
	var S := SimState.new()
	SimCore.newMatch(S, 7, {"p1": true, "p2": true}, {"horde": false, "intro": false, "planet": 5, "planetGen": 3})
	SimState.treeLooks = 0
	var hashes: Array = []
	var events: Array = []
	var mark = null
	var had: Array = [0, 0]
	var rolled: bool = false
	var t: int = 0
	while t < TICKS and S.game.ko == null:
		if back and not rolled and t == 1200:
			mark = NetSnapshot.take(S)
			had = [hashes.size(), events.size()]
		if back and not rolled and t == 1500:
			NetSnapshot.restore(S, mark)
			hashes.resize(had[0])
			events.resize(had[1])
			t = 1200
			rolled = true
		_hand(S, t)
		SimCore.step(S)
		for e in S.out.fx:
			if e.type == "fire" or e.type == "debris":
				events.append("%d %s %d %.3f" % [t, e.type, e.n, e.x])
		S.out.fx.clear()
		S.out.feed.clear()
		t += 1
		if t % 60 == 0:
			hashes.append(SimHash.stateHash(S).gameplay)
	var res: Dictionary = {"hashes": hashes, "events": events, "down": S.tAlive.count(0), "trees": S.trees.size(), "looks": SimState.treeLooks, "rolled": rolled}
	SimState.treeWalkAll = false
	return res


## A tree record moved after a snapshot, looked up where it went, and put back by the restore: a blow over its old place.
func _putBack(walk: bool, keep: bool) -> Dictionary:
	SimState.treeWalkAll = walk
	SimState.treeKeepIndex = keep
	var S := SimState.new()
	SimCore.newMatch(S, 7, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 5, "planetGen": 3})
	var i: int = S.trees.size() / 2
	while not S.trees[i].alive:
		i += 1
	var was: float = S.trees[i].x
	var mark = NetSnapshot.take(S)
	S.trees[i].x = SimWrap.wrap(was + 0.5 * SimConst.W)
	S.treesNear(S.trees[i].x, 50.0)   # the buckets, made with the tree on the far side
	NetSnapshot.restore(S, mark)
	var back: bool = S.trees[i].x == was
	WorldStructures.damageArea(S, was, WorldTerrain.groundY(S, was) + 20.0, 600.0, 10.0, S.fighters[1])
	var res: Dictionary = {"back": back, "fell": not S.trees[i].alive, "alive": S.tAlive.duplicate()}
	SimState.treeWalkAll = false
	SimState.treeKeepIndex = false
	return res


func _init() -> void:
	var walked: Dictionary = _putBack(true, false)
	var found: Dictionary = _putBack(false, false)
	var kept: Dictionary = _putBack(false, true)
	_ok(walked.back and walked.fell and found.back and found.fell and found.alive == walked.alive, "a rollback puts a tree record back: a blow at its place fells the same trees as the walk of every tree")
	_ok(kept.back and not kept.fell and kept.alive != walked.alive, "control: with the buckets kept through the rollback the blow misses that tree")
	var old: Dictionary = _fight(true, false)
	var cur: Dictionary = _fight(false, false)
	var rb: Dictionary = _fight(false, true)
	_ok(old.down > 20 and old.events.size() > 20 and old.hashes.size() > 10, "control: %d trees, %d down, %d events, %d checkpoints" % [old.trees, old.down, old.events.size(), old.hashes.size()])
	_ok(cur.hashes == old.hashes and cur.events == old.events, "by place: the same state every 60 ticks and the same events in order as the walk of every tree")
	_ok(rb.rolled and rb.hashes == old.hashes and rb.events == old.events, "the same after a rollback of 300 ticks")
	_ok(cur.looks * 4 < old.looks, "trees looked at by craters and blows: %d walking every tree, %d by place" % [old.looks, cur.looks])
	print("tree_place_check: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
