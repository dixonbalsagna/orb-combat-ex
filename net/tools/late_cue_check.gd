## Warnings on two PCs (docs/net/pending/late-warnings). Two bots over the in-memory loopback: a run with no lag gives
## the true warnings; the same inputs over a slow link must give each of them to BOTH games, at most NEAR ticks out.
## No sockets. --negative-control turns the mend off and passes only if warnings are then missing.
##   godot --headless --path . --script res://net/tools/late_cue_check.gd -- [--ticks=3600] [--seed=1] [--profile=p160] [--pileon] [--negative-control]
extends SceneTree

const NEAR: int = 8

## The bots hold no button, so no charge would ever be built: this holds heavy, then the signature, on a fixed round.
class Holder extends RefCounted:
	var inner
	var n: int = 0
	var who: int = 0
	var word: int = 0

	func next() -> int:
		var i: SimIntent = SimIntent.unpack(inner.next())
		var w = inner.get("word")
		word = int(w) if w != null else 0
		var at: int = (n + who * 131) % 300
		n += 1
		if at < 100:
			i.heavy = at == 0
			i.heavyHeld = true
		elif at >= 150 and at < 250:
			i.sig = at == 150
			i.sigHeld = true
		return SimIntent.pack(i)


var ticks: int = 3600
var seed_: int = 1
var setup: Dictionary = {}


func _init() -> void:
	var profile: String = "p160"
	var pile: bool = false
	var control: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--seed="):
			seed_ = int(a.substr(7))
		elif a.begins_with("--profile="):
			profile = a.substr(10)
		elif a == "--pileon":
			pile = true
		elif a == "--negative-control":
			control = true
	setup = NetLan.SETUP.duplicate(true)
	setup["horde"] = pile
	NetBot.brawler = pile
	NetLan.lateForce = 1
	var cues: Array = NetLan.lateWarnings()
	var truth: Dictionary = _run("lan", cues, [])
	var slow: Dictionary = _run(profile, cues, [] if control else cues)
	var want: Array = truth.got[0].filter(func(r): return r[0] < ticks - 4 * NEAR)
	var missing: Array = [0, 0]
	var doubles: Array = [0, 0]
	var kinds: Dictionary = {}   # kind: [true, missing on either PC]
	for w in want:
		if not kinds.has(w[1]):
			kinds[w[1]] = [0, 0]
		kinds[w[1]][0] += 1
	for k in range(2):
		var used: Array = []
		used.resize(slow.got[k].size())
		used.fill(false)
		for w in want:
			var found: int = -1   # the nearest of the alike ones still unused: late cues arrive out of order
			for i in range(slow.got[k].size()):
				if not used[i] and _same(slow.got[k][i], w) and (found < 0 or absi(slow.got[k][i][0] - w[0]) < absi(slow.got[k][found][0] - w[0])):
					found = i
			if found >= 0:
				used[found] = true
			else:
				missing[k] += 1
				kinds[w[1]][1] += 1
				if not control and missing[k] <= 6:   # name them, so a red row says which
					var near: Array = slow.got[k].filter(func(r): return r[1] == w[1] and r[2] == w[2] and absi(r[0] - w[0]) <= 4 * NEAR)
					print("  PC %d lacks %s  (it got of that kind and fighter near then: %s)" % [k + 1, str(w), str(near)])
		for i in range(slow.got[k].size()):
			if not used[i]:
				for j in range(slow.got[k].size()):
					if used[j] and _same(slow.got[k][i], slow.got[k][j]):
						doubles[k] += 1
						break
	var lost: int = missing[0] + missing[1]
	print("late_cue_check  %s  seed %d  %d ticks  %s, mend %s" % ["Pile-On" if pile else "duel", seed_, ticks, profile, "OFF (control)" if control else "on"])
	print("  true warnings %d   with no lag rollbacks %d   slow link rollbacks %d, deepest %d   missing: PC 1 %d, PC 2 %d   given twice: %d, %d" % [
		want.size(), truth.rollbacks, slow.rollbacks, slow.deepest, missing[0], missing[1], doubles[0], doubles[1]])
	for kind in kinds:
		print("  %-16s true %d, missing %d" % [kind, kinds[kind][0], kinds[kind][1]])
	var staged: bool = want.size() > 0 and slow.rollbacks > 0
	var good: bool = staged and ((lost > 0) if control else (lost == 0 and doubles[0] + doubles[1] == 0))
	if not staged:
		print("  nothing was tested: no warning happened, or the slow link never rolled back")
	print("late_cue_check: %s" % ("PASS" if good else "FAIL"))
	quit(0 if good else 1)


## [tick, kind, actor, text, source]: the same warning, at most NEAR ticks out.
static func _same(a: Array, b: Array) -> bool:
	return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4] and absi(a[0] - b[0]) <= NEAR


## One match. `cues` are the kinds read off each game's output; `mend` is what the sessions may hand over late.
func _run(profile: String, cues: Array, mend: Array) -> Dictionary:
	var L := NetLoopback.make(seed_, setup, NetLoopback.PROFILES[profile], 2, seed_, seed_ * 31 + 7)
	var got: Array = [[], []]
	for k in range(2):
		var h := Holder.new()
		h.inner = L.peers[k].bot
		h.who = k
		L.peers[k].bot = h
	for p in L.peers:
		p.session.presentOut = true
		p.session.lateCues = mend
	while L.frames < ticks * 4 + 600:
		L.step(ticks)
		var done: bool = true
		for k in range(2):
			var s: NetSession = L.peers[k].session
			for e in s.S.out.fx:
				if e.type == "cue" and cues.has(e.kind):
					got[k].append([e.tick, e.kind, e.actor, e.text, e.source])
			s.S.out.fx.clear()
			s.S.out.feed.clear()
			if s.frame < ticks or s.finalTo < ticks:
				done = false
		if done:
			break
	var out: Dictionary = {"got": got, "rollbacks": 0, "deepest": 0}
	for p in L.peers:
		out.rollbacks += p.session.rollbacks
		out.deepest = maxi(out.deepest, p.session.maxDepth)
	L.close()
	return out
