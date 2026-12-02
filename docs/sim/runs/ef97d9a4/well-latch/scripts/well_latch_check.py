"""well_latch_check.py <tree>: well_check's row for the latch through a capped or committed snap (Encounter's snap park on the well).
Adds _latchSnap() and its call, and names it in the header. Scratch tool (Simulation)."""
import sys

p = sys.argv[1] + "/sim/core/tools/well_check.gd"
s = open(p, encoding="utf-8", newline="").read()

old_head = """## draw's three arms (in silence, capped, off), the knock-back latch and the director's charge, and with the well on: two runs,
## a rollback and a recorded replay for each arm."""
new_head = """## draw's three arms (in silence, capped, off), the knock-back latch and the director's charge, the latch through a capped or
## committed snap (with Encounter's snap park), and with the well on: two runs, a rollback and a recorded replay for each arm."""

row = '''## A capped or committed snap flies as a point rush (Encounter's snap rules), and it's his own approach, so his latch stays his.
## A tap, then hands off: through the flight, its end and 30 quiet ticks his latch never drops, no point rush flies once his
## approach has ended, and both fighters count their silence to quietTicks, so the rest arm draws again. Needs the snap park.
func _latchSnap() -> void:
	var qt: int = int(SimWell.cfg().draw.quietTicks)
	for c in [["capped, it misses", 2.5, false], ["capped, it's caught", 1.9, false], ["committed by his dodge", 1.0, true]]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, 41, {"p1": false, "p2": false}, {"v2": [true, true], "intro": false, "well": true, "wellDraw": "off"})
		var feed: Array = []
		for _k in range(5):
			_snapStep(S, null, null, feed)
		var A = S.fighters[0]
		var D = S.fighters[1]
		D.x = SimWrap.wrap(A.x + 15.0 * 75.0)
		A.y = maxf(WorldTerrain.groundY(S, A.x), WorldTerrain.groundY(S, D.x)) + 900.0
		D.y = A.y
		for f in [A, D]:
			f.vx = 0.0
			f.vy = 0.0
			f.ki = 100.0
			f.hp = 100000.0
			f.rush = null
			f.state = "free"
			f.stunTicks = 0
		_snapStep(S, null, null, feed)
		var tap := SimIntent.new()
		tap.light = true
		tap.lightHeld = true
		_snapStep(S, tap, null, feed)
		for _t in range(40):
			if A.rush != null and SimDir.approaching(A):
				break
			_snapStep(S, null, null, feed)
		var flew: bool = A.rush != null and SimDir.approaching(A)
		var dx: float = float(c[1]) * 75.0 / float(maxi(1, DirInterrupt.gi(A, DirInterrupt.APPR_LEFT)))
		var point: int = 0   # ticks his point rush flew in his approach
		var stray: int = 0   # ... and after it had ended
		var down: int = 0    # ticks his latch was down
		var dodged: bool = false
		for _t in range(200):
			if not SimDir.approaching(A) and DirBrawl.exOf(S) == null and A.state == "free" and A.rush == null:
				break
			var b = null
			if c[2] and not dodged and SimDir.approaching(A) and A.rush != null:
				b = SimIntent.new()
				b.dodge = true
				dodged = true
			_snapStep(S, null, b, feed)
			if SimDir.approaching(A) and A.rush != null:
				D.x = SimWrap.wrap(D.x + dx)   # the rival drifts while it flies (by hand)
			if A.rush != null and A.rush.tgt == null:
				if SimDir.approaching(A):
					point += 1
				else:
					stray += 1
			if A.wel.own == 0:
				down += 1
		for _t in range(30):
			_snapStep(S, null, null, feed)
			if A.wel.own == 0:
				down += 1
		var word: String = "SNAP COMMITTED" if c[2] else "SNAP CAPPED"
		var fed: bool = false
		for l in feed:
			fed = fed or String(l).find(word) >= 0
		ok(flew and fed and point > 0 and stray == 0 and down == 0 and A.wel.own == 1 and A.wel.quiet == qt and D.wel.quiet == qt,
			"a snap %s, after a tap: his latch stays his (down %d ticks), its point rush flies only in his approach (%d in it, %d after), and both fall silent again (quiet %d and %d of %d)" % [c[0], down, point, stray, A.wel.quiet, D.wel.quiet, qt])
		print("well: snap latch: %s: %s fed, a point rush for %d ticks of his approach and %d after it, his latch down %d ticks, quiet %d and %d after 30 still ticks" % [c[0], word, point, stray, down, A.wel.quiet, D.wel.quiet])
		SimCore.dispose(S)


## One tick of _latchSnap's: these intents (none: hands off), the feed kept.
func _snapStep(S: SimState, a, b, feed: Array) -> void:
	SimCore.step(S, [a if a != null else SimIntent.new(), b if b != null else SimIntent.new()])
	for l in S.out.feed:
		feed.append("%s: %s" % [str(l.tag), str(l.sub)])
	S.out.fx.clear()
	S.out.feed.clear()


'''

anchor = "## Slot order changes nothing (S2's review)"
assert s.count(old_head) == 1 and s.count(anchor) == 1 and s.count("\t_drawApproach()\n") == 1, "well_check isn't as parked"
s = s.replace(old_head, new_head)
s = s.replace(anchor, row + anchor)
s = s.replace("\t_drawApproach()\n", "\t_drawApproach()\n\t_latchSnap()\n")
open(p, "w", encoding="utf-8", newline="").write(s)
print("well_latch_check: the row, its call and the header")
