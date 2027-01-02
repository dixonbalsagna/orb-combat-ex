extends SceneTree
## A charge let go whose last step alone falls short takes one more tick, once (data/director/interrupts.json brawl.chargeClose.lastStep; DirBrawl.chargeWaits; docs/design/press-decides.md section 2). Duels only:
## it's the brawl's rule. It sets the switch both ways itself, and it looks for its own misses, so it stands on no one place:
##   by hand    a charge a tick from its contact, the rival put a step and a bit away: every kind of charge, from either side, and the computer's
##   left       the way it was found: the stick let go at stage 2 after a rival who dodged away, over a range of the rival's speeds
##   played     a scripted player against the computer: how many charges let go in a brawl take the extra tick. Printed, for Game Design; it judges nothing
##   godot --headless --path . --script res://sim/director/tools/charge_last_step_check.gd [-- --seeds=4 --ticks=1800] [--only=hand,left,played] [--negative-control]
## --negative-control: the switch stays off where a row turns it on. Every row about the extra tick must fail then, and every other row still hold: exit 0 when that's so.

const NAMES: Array = ["player one", "player two"]
const CHARGES: Array = [["b", 38, 1.0, "B at the first flash"], ["b", 50, 1.0, "B at the full flash"], ["stick", 36, 1.0, "the stick at stage 2"], ["stick", 50, 4.0, "the stick at stage 3"]]   # [the hand, the tick it's let go, the tier, its name]
const LET_GO: int = 40   # the left rows: the tick the stick is let go

var fails: int = 0
var control: bool = false
var caught: int = 0   # --negative-control: the rows about the extra tick that failed without it
var brain = null   # the computer's, kept while its fighter is staged by hand


func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	fails += 0 if c else 1


## A row about the extra tick: without the rule it must fail.
func rule(c: bool, what: String) -> void:
	if not control:
		ok(c, what)
		return
	caught += 0 if c else 1
	ok(not c, "without the rule this row fails: " + what)


func _switch(on: bool) -> void:
	DirBrawl.cfg().chargeClose["lastStep"] = on and not control


## A duel with both fighters idle, `gapBh` past striking distance.
func _stage(seed: int, tier: float, gapBh: float = 0.0) -> SimState:
	SimInputData.load_and_apply()
	DirAI.level = "medium"
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, {"horde": false, "intro": false, "v2": [true, true]})
	brain = S.fighters[1].ai
	S.fighters[1].ai = null
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	S.fighters[1].x = SimWrap.wrap(S.fighters[0].x + float(DirData.contact().offset) + gapBh * DirInterrupt.BH)
	S.fighters[1].y = S.fighters[0].y
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	for f in S.fighters:
		f.tier = tier
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## Which way the rival of slot `me` is: 1 right, -1 left.
func _to(S: SimState, me: int) -> float:
	return 1.0 if SimWrap.sdx(S.fighters[me].x, S.fighters[1 - me].x) >= 0.0 else -1.0


## The hand's inputs at tick t of a hold let go at `rel`, aimed at the rival.
func _pad(hand: String, t: int, rel: int, to: float) -> SimIntent:
	var i := SimIntent.new()
	if hand == "b":
		i.sig = t == 0
		i.sigHeld = t >= 0 and t < rel
	else:
		i.rsStart = t == 0
		i.rsHeld = t >= 0 and t < rel
		i.rsRelease = t == rel
		i.rsDir = SimStrikeRead.RIGHT if to > 0.0 else SimStrikeRead.LEFT
		i.rsLevel = 3 if t >= 46 else (2 if t >= 28 else (1 if t >= 12 else 0))
	return i


func _both(me: int, mine, theirs) -> Array:
	return [mine, theirs] if me == 0 else [theirs, mine]


## Nobody presses anything; the computer, when it's the one who let go, has no pad at all.
func _nothing(_S: SimState, _t: int, me: int, cpu: bool) -> Array:
	var mine = null
	if not cpu:
		mine = SimIntent.new()
	return _both(me, mine, SimIntent.new())


## The charge on its way from slot `me` that has taken its extra tick, or null.
func _waiting(S: SimState, me: int):
	var ex = DirBrawl.exOf(S)
	if not DirBrawl.isBrawl(ex):
		return null
	for b in ex.beats:
		if not b.done and b.op == "strike" and b.args != null and b.args.get("brawl", false) and b.args.has("waited") and not bool(b.args.get("sure", false)) and DirBrawl.chargeCloses(b.args) and (ex.A if String(b.args.a) == "A" else ex.D) == S.fighters[me]:
			return b.args
	return null


## Plays `ticks` from a kept state with the switch on or off. before(S) sets it up; drive(S, t) gives the two inputs. What became of slot me's blow, in live ticks from there.
func _run(S: SimState, snap, me: int, on: bool, ticks: int, before: Callable, drive: Callable) -> Dictionary:
	NetSnapshot.restore(S, snap)
	_switch(on)
	before.call(S)
	var r := {"land": -1, "dmg": 0.0, "miss": -1, "why": "", "open": 0, "misses": 0, "waits": 0, "hash": ""}
	var live: int = 0
	for t in range(ticks):
		var ij: Array = drive.call(S, t)
		if not SimCore.step(S, ij):
			S.out.fx.clear()
			S.out.feed.clear()
			continue
		for e in S.out.fx:
			if e.type == "damage" and int(e.attacker) == me and int(e.victim) == 1 - me and String(e.kind) != "impact" and int(r.land) < 0:
				r.land = live
				r.dmg = float(e.amount)
			elif e.type == "cue" and String(e.kind) == "miss" and int(e.actor) == me:
				r.misses += 1
				if int(r.miss) < 0:
					r.miss = live
					r.why = String(e.text)
					r.open = int(e.n)
		if _waiting(S, me) != null:
			r.waits += 1
		S.out.fx.clear()
		S.out.feed.clear()
		live += 1
	r.hash = String(SimHash.stateHash(S).gameplay)
	_switch(false)
	return r


## What the extra tick owes: off, the blow fell short at one tick; on, it lands at the next, for what it does beside the rival.
func _paid(off: Dictionary, on: Dictionary, dmg: float) -> bool:
	return int(off.land) < 0 and int(off.miss) >= 0 and int(on.waits) == 1 and int(on.misses) == 0 and int(on.land) == int(off.miss) + 1 and absf(float(on.dmg) - dmg) < 0.05


# ---------------------------------------------------------------- by hand

## A charge of slot me's let go beside an idle rival, one tick from its contact: [S, the kept state], or [] when none came.
func _brink(hand: String, rel: int, tier: float, me: int, cpu: bool) -> Array:
	var S: SimState = _stage(11, tier)
	for t in range(rel + 40):
		var f = S.fighters[me]
		if t > rel and DirBrawl._g(f, DirBrawl.LINE) == 1 and DirBrawl._g(f, DirBrawl.CONTACT) - DirBrawl._now(S) == 1:
			if cpu:
				S.fighters[me].ai = brain
			return [S, NetSnapshot.take(S)]
		SimCore.step(S, _both(me, _pad(hand, t, rel, _to(S, me)), SimIntent.new()))
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	return []


## The rival put `far` units past striking distance as the blow arrives, and no rush left to carry the attacker there: only the last step can.
func _shove(S: SimState, me: int, far: float) -> void:
	var f = S.fighters[me]
	var o = S.fighters[1 - me]
	f.rush = null
	o.x = SimWrap.wrap(f.x + _to(S, me) * (float(DirData.contact().offset) + far))
	o.y = f.y


## ... and the same again on every tick after the first.
func _shoveOn(S: SimState, t: int, me: int, cpu: bool, far: float) -> Array:
	if t > 0:
		_shove(S, me, far)
	return _nothing(S, t, me, cpu)


## ... against a rival in a dodge.
func _shoveDodge(S: SimState, me: int, far: float) -> void:
	_shove(S, me, far)
	S.fighters[1 - me].act.dodgeTick = S.tick


func _handRows() -> void:
	for c in CHARGES + [["stick", 14, 1.0, "the stick at stage 1"]]:
		for who in [0, 1, 2]:   # 2: the computer, in the second place
			var me: int = mini(who, 1)
			var name: String = String(c[3]) + ", " + ("the computer" if who == 2 else NAMES[who])
			var q: Array = _brink(c[0], c[1], c[2], me, who == 2)
			if q.is_empty():
				ok(false, name + ": no charge came to its contact, so this row shows nothing")
				continue
			var S: SimState = q[0]
			var idle: Callable = _nothing.bind(me, who == 2)
			var beside: Dictionary = _run(S, q[1], me, false, 8, _shove.bind(me, 0.0), idle)
			var shorts: Array = []   # how far off, of each that took its extra tick
			var landed: int = 0
			var missed: int = 0
			var bad: Array = []
			for k in range(19):
				var far: float = 36.0 + 2.0 * k
				var off: Dictionary = _run(S, q[1], me, false, 8, _shove.bind(me, far), idle)
				var on: Dictionary = _run(S, q[1], me, true, 8, _shove.bind(me, far), idle)
				landed += 1 if int(off.land) >= 0 else 0
				missed += 1 if int(off.miss) >= 0 else 0
				if int(on.waits) > 0:
					shorts.append(far)
					if not _paid(off, on, float(beside.dmg)):
						bad.append("%.0f off: without it %s, with it %s" % [far, str(off), str(on)])
				elif String(on.hash) != String(off.hash):
					bad.append("%.0f off: no extra tick, and yet another match" % far)
			if int(c[1]) == 14:
				ok(shorts.is_empty() and missed > 0 and bad.is_empty(), "%s: let go before it closes the gap, it never takes the tick (%d of 19 fall short, as without it) %s" % [name, missed, str(bad)])
				SimCore.dispose(S)
				continue
			rule(not shorts.is_empty() and bad.is_empty(), "%s: with the last step alone short (%s units off) it lands one tick later for what it does beside the rival (%.1f), and every other try is the same to the bit (%d land as they are) %s" % [name, ("%.0f to %.0f" % [shorts[0], shorts[-1]]) if not shorts.is_empty() else "never", float(beside.dmg), landed, str(bad)])
			ok(landed > 0, "... and some of those tries do land without it (%d)" % landed)
			var at: float = float(shorts[shorts.size() / 2]) if not shorts.is_empty() else 52.0
			var held: Dictionary = _run(S, q[1], me, true, 8, _shove.bind(me, at), _shoveOn.bind(me, who == 2, at))
			rule(int(held.land) < 0 and int(held.waits) == 1 and int(held.misses) == 1 and int(held.miss) == 1 and String(held.why) == "reach" and int(held.open) > 0, "... short again on that tick it meets nothing, and says so: never a second try (%s)" % str(held))
			var dOff: Dictionary = _run(S, q[1], me, false, 8, _shoveDodge.bind(me, at), idle)
			var dOn: Dictionary = _run(S, q[1], me, true, 8, _shoveDodge.bind(me, at), idle)
			ok(int(dOn.waits) == 0 and int(dOn.land) < 0 and String(dOn.hash) == String(dOff.hash), "... and against a rival in a dodge it doesn't take it (%s)" % str(dOn))
			SimCore.dispose(S)


# ---------------------------------------------------------------- after a rival who left

## The stick held to stage 2 by slot me and the rival gone by a dodge d ticks before it's let go: [S, the state just before the let-go].
func _left(seed: int, d: int, me: int) -> Array:
	var S: SimState = _stage(seed, 1.0)
	for t in range(LET_GO):
		var to: float = _to(S, me)
		var j := SimIntent.new()
		j.dodge = t == LET_GO - d
		j.mx = to if t >= LET_GO - d else 0.0
		SimCore.step(S, _both(me, _pad("stick", t, LET_GO, to), j))
		S.out.fx.clear()
		S.out.feed.clear()
	return [S, NetSnapshot.take(S)]


func _faster(S: SimState, me: int, by: float) -> void:
	S.fighters[1 - me].vx += _to(S, me) * by


## The let-go, and the rival still flying away.
func _chase(S: SimState, t: int, me: int) -> Array:
	var j := SimIntent.new()
	j.mx = _to(S, me)
	return _both(me, _pad("stick", LET_GO + t, LET_GO, _to(S, me)), j)


## The rival's speed as it's let go is turned up and down by up to 2 units a tick, as another fighter's would be, so the rows find the miss on any ground.
func _leftRows() -> void:
	for me in [0, 1]:
		var tries: int = 0
		var lands: int = 0
		var shorts: Array = []
		var bad: Array = []
		for seed in [11, 3]:
			for d in [12, 13]:
				var q: Array = _left(seed, d, me)
				var S: SimState = q[0]
				for k in range(-20, 21):
					var off: Dictionary = _run(S, q[1], me, false, 30, _faster.bind(me, 6.0 * k), _chase.bind(me))   # (6 a second: a tenth of a unit a tick)
					var on: Dictionary = _run(S, q[1], me, true, 30, _faster.bind(me, 6.0 * k), _chase.bind(me))
					tries += 1
					lands += 1 if int(off.land) >= 0 else 0
					if int(on.waits) > 0:
						shorts.append("seed %d, %d ticks, %+.1f" % [seed, d, 0.1 * k])
						if not (int(off.land) < 0 and int(off.miss) >= 0 and int(on.waits) == 1 and int(on.misses) == 0 and int(on.land) == int(off.miss) + 1):
							bad.append("%s: without it %s, with it %s" % [shorts[-1], str(off), str(on)])
					elif String(on.hash) != String(off.hash):
						bad.append("seed %d, %d ticks, %+.1f: no extra tick, and yet another match" % [seed, d, 0.1 * k])
				SimCore.dispose(S)
		print("      %s lets the stick go at stage 2, 12 or 13 ticks after a dodge, at 41 speeds on 2 grounds: %d of %d land as they are, %d fall short on the last step: %s" % [NAMES[me], lands, tries, shorts.size(), "; ".join(shorts.slice(0, 12))])
		if me == 0:
			rule(not shorts.is_empty(), "player one's last step falls short somewhere in these tries, so the row below shows something (%d)" % shorts.size())
		ok(bad.is_empty() and lands > 0, "%s: each of those lands a tick later, and every other try is the same to the bit %s" % [NAMES[me], str(bad.slice(0, 4))])


# ---------------------------------------------------------------- played

## A scripted player who holds the same charge over and over, going after the computer (Medium): what became of each one let go in a brawl. [let go, landed, fell short, took the extra tick, landed on it].
func _played(seed: int, hand: String, hold: int, tier: float, ticks: int, on: bool) -> Array:
	var S: SimState = _stage(seed, tier)
	S.fighters[1].ai = brain
	_switch(on)
	var n: Array = [0, 0, 0, 0, 0]
	var open: int = -1   # the live tick of the let-go still to be answered
	var took: bool = false
	var last = null
	var live: int = 0
	for t in range(ticks):
		var to: float = _to(S, 0)
		var i: SimIntent = _pad(hand, t % (hold + 24), hold, to)
		var gap: float = DirBands.dist(S.fighters[0], S.fighters[1]) - float(DirData.contact().offset)
		i.mx = to if gap > DirInterrupt.BH else 0.0
		S.fighters[0].ki = 100.0
		var stepped: bool = SimCore.step(S, [i, null])
		for e in S.out.fx:
			var mine: bool = "actor" in e and int(e.actor) == 0
			var let: bool = false
			if e.type == "cue" and mine and String(e.kind) == "stick_release":
				let = hand == "stick" and String(e.text) != "beam" and int(String(e.source)) >= 2
			elif e.type == "cue" and mine and String(e.kind) == "blow" and String(e.text) == "release":
				let = hand == "b" and float(e.x) > 0.0
			if let:
				n[0] += 1
				open = live
				took = false
			elif open >= 0 and e.type == "damage" and int(e.attacker) == 0 and int(e.victim) == 1 and String(e.kind) != "impact":
				n[1] += 1
				n[4] += 1 if took else 0
				open = -1
			elif open >= 0 and e.type == "cue" and mine and String(e.kind) == "miss":
				n[2] += 1
				open = -1
		var w = _waiting(S, 0)
		if w != null and not is_same(w, last):
			n[3] += 1
			took = true
			last = w
		live += 1 if stepped else 0
		if open >= 0 and live - open > 20:
			open = -1   # stopped, or the fight went elsewhere: neither landed nor short
		S.out.fx.clear()
		S.out.feed.clear()
		if S.game.ko != null:
			break
	_switch(false)
	SimCore.dispose(S)
	return n


func _playedRows(seeds: int, ticks: int) -> void:
	for c in [["stick", 34, 1.0, "the stick let go at stage 2"], ["stick", 52, 4.0, "the stick let go at stage 3"], ["b", 38, 1.0, "B let go past the first flash"]]:
		for on in [false, true]:
			var sum: Array = [0, 0, 0, 0, 0]
			for sd in range(1, seeds + 1):
				var n: Array = _played(sd, c[0], c[1], c[2], ticks, on)
				for k in range(5):
					sum[k] += int(n[k])
			print("COUNT  %s in a brawl, the last-step switch %s, %d matches of %d ticks against the computer (Medium): %d let go, %d landed, %d met nothing%s" % [c[3], "on" if on else "off", seeds, ticks, sum[0], sum[1], sum[2], ("; %d took the extra tick, %d of them landed" % [sum[3], sum[4]]) if on else ""])
			if on:
				ok(int(sum[0]) > 0, "... the count has something to count (%d)" % int(sum[0]))


func _init() -> void:
	var seeds: int = 4
	var ticks: int = 1800
	var only: Array = ["hand", "left", "played"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.substr(8))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--only="):
			only = Array(a.substr(7).split(","))
		elif a == "--negative-control":
			control = true
			only = ["hand", "left"]
	var inData: bool = bool(DirBrawl.cfg().get("chargeClose", {}).get("lastStep", false))
	DirInterrupt.setGrabChargeForce(1)   # as in Orb's state: a charge outlives its brawl, and goes after a rival who left
	print("      the data has the last step %s; every row sets it itself. The grab charge is on in every row, as in Orb's state; no Pile-On." % ("on" if inData else "off"))
	if only.has("hand"):
		_handRows()
	if only.has("left"):
		_leftRows()
	if only.has("played"):
		_playedRows(seeds, ticks)
	_switch(inData)
	DirInterrupt.setGrabChargeForce(-1)
	DirAI.level = ""
	if control:
		print("      without the rule %d rows about the extra tick fail" % caught)
		ok(caught > 0, "negative control: these rows can see the rule")
	print("CHARGE LAST STEP: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
