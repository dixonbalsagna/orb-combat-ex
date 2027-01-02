extends SceneTree
## The skid's ways out under rollback (Netcode, 2026-12-24; docs/architecture/skid-ways.md). Hold LT and you dig in; let go and you get up, or, too soon,
## you fall. A PC predicts the other player's LT as still held and never predicts the let-go (it is an edge), so a try that reaches it late is a
## tick it has to run again. Two sessions with the LAN game's own settings, no transport: each hears the other's input LATE ticks after it has run
## the tick. A row's inputs come from one PC playing it alone (a policy that reads the match), then are replayed into the two. Both must then have,
## tick for tick, that PC's digest and skid events, and its whole state's hash at the end. A row counts the skids, the digs, the tries and the ticks
## run again that it really saw, and fails at zero.
## Every row runs on big planets 7 and 4 and on medium planet 4, on the planets as the data and --trial have them. Its ground is searched: open flat
## ground as it lies, else the least uneven stretch with no house and no water (either is made level under the skid, as before). The row prints the
## place and how far the ground is open there; with none it "saw nothing" and is red.
##
## Run: godot --headless --path . --script res://net/tools/skid_rollback_check.gd -- [--trial] [--negative-control] [--cost] [--ground=7:big,4:big,4:medium]
## The stage also forces the slide's own two: the trench on, sliding on below 900.
## Every new skid switch is on in every row, whatever the data says: the skid (the setup's "skid"), hands off, shots in a skid and the throw along
## the ground (their owners' tool forces). No row fires a shot, so the shots' switch is on and not exercised. --trial: Orb's trial switches too
## (net/tools/trial.gd), as a build that is played has them.
## A throw row's tier is the one at which its try can happen with the data as it is: at tier 3 the slide can end before it is slow enough to get up.
## --negative-control: one tick's input is left out of the replay: the PC that hears it late keeps what it had guessed for that tick (the try's; the
## release's where the throw starts in a re-run, and on the let-go after the skid, which by design does nothing). The hash row must then fail in every
## row. --cost: the saved state's size and the time of one re-run, with the skid's switches off and on.

const BH: float = 75.0
const DELAY: int = 2        # the LAN game's input delay
const LATE: int = 7         # ticks after a PC has run a tick that the other player's input for it reaches it
const HOLD_FROM: int = 10   # the tick the thrower's stick goes across
const EARLY: int = 20       # the tick LT goes down, before the throw ("a hold from before the throw counts")
const BEFORE: int = 3       # the throw row: LT goes down this many ticks before the send, so both PCs run the send again
const SOON: int = 2         # too soon: let go this many ticks after the hands go in (SK-23)
const PRESS_LATE: int = 15  # late: LT first pressed this many ticks after the touch (SK-23)
const UP_TRY: float = 1000.0   # in time: let go under this (the core gets them up under 1200, or 900 on a battered leg)
const AFTER: int = 40       # ticks compared past the last skid's end
const MOST: int = 1500      # the most ticks a row may take
const SEED: int = 11
const WANT: float = 3500.0   # the open ground a skid needs ahead of it
const GROUNDS: Array = [[7, "big"], [4, "big"], [4, "medium"]]   # the planets and sizes every row runs on (--ground= picks others)
const SHOW: int = 250         # the most columns of open ground a row counts (8,000 units)
const LONG: int = 150         # the ground under each skid is made level over this many columns (64 body heights), so no crest throws the body off it
const SETUP: Dictionary = {"intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium", "v2": [true, true], "slots": ["PROTAGONIST", "RIVAL"], "skid": true}
## seat: who throws. kind: what the thrown player does with LT (two kinds: both are put into a skid at once, no throw).
const CASES: Array = [
	{"id": "soon", "what": "the try too soon", "seat": 0, "tier": 3.0, "kind": "soon"},
	{"id": "time", "what": "the try in time, the thrower pressing X", "seat": 1, "tier": 2.0, "kind": "time", "chase": true},
	{"id": "late", "what": "LT pressed late, the try after it", "seat": 0, "tier": 2.0, "kind": "late"},
	{"id": "after", "what": "a let-go after the skid has ended", "seat": 1, "tier": 2.0, "kind": "after"},
	{"id": "throw", "what": "a throw that starts during a re-run", "seat": 0, "tier": 2.0, "kind": "time", "during": true},
	{"id": "both", "what": "both players skidding at once", "seat": 0, "tier": 3.0, "kind": "soon", "other": "time", "speeds": [4600.0, 2600.0]},   # the two put straight into a skid
]

var fails: int = 0
var su: Dictionary = SETUP.duplicate(true)


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print("%s  %s" % ["  ok" if c else "FAIL", what])


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var negative: bool = "--negative-control" in args
	print("Orb Combat EX skid rollback check   Godot %s%s" % [Engine.get_version_info().string, "   negative control" if negative else ""])
	if "--trial" in args:
		var why: String = NetTrial.apply(true)
		if why != "":
			print("FAIL  " + why)
			quit(1)
			return
		su.merge(NetTrial.SETUP, true)
		su["horde"] = false
		print("      %s" % NetTrial.line())
	var grounds: Array = GROUNDS
	for a in args:
		if a.begins_with("--ground="):
			grounds = []
			for g in a.substr(9).split(",", false):
				var p: PackedStringArray = g.split(":")
				grounds.append([int(p[0]), p[1] if p.size() > 1 else "medium"])
	su["planet"] = int(grounds[0][0])   # planet-gen: SETUP names 3
	su["planetSize"] = String(grounds[0][1])
	_switches(true)
	print("      on: the trench (%s), sliding on below %.0f" % [WorldTrench._on, WorldContact.K_ENDBELOW])
	print("      on: the skid (setup), hands off, shots in a skid, the throw along the ground; the data's own: skid.json %s, hands off %s, the trench %s" % [
		"on" if SimSkid.enabled() else "off", "on" if bool(DirHands.cfg().get("enabled", false)) else "off", "on" if WorldTrench.on() else "off"])
	if "--cost" in args:
		_cost()
		_switches(false)
		quit(0 if fails == 0 else 1)
		return
	var differed: int = 0
	var rows: int = 0
	for g in grounds:
		su["planet"] = int(g[0])   # planet-gen: SETUP names 3
		su["planetSize"] = String(g[1])
		ok(WorldPlanetSize.nameOf(su) == String(g[1]), "planet %d plays at the size asked for, %s (%d columns)" % [g[0], g[1], WorldPlanetSize.colsOf(su)])
		print("  planet %d, %s, generation %d, seed %d, %s" % [g[0], g[1], int(su.planetGen), SEED, "the new planets" if WorldStarts.setName() == "new-planet" else "today's planets"])
		for c in CASES:
			var d: Dictionary = c.duplicate()
			d["what"] = "%d %s, %s" % [g[0], g[1], c.what]
			rows += 1
			differed += 1 if _case(d, negative) else 0
	_switches(false)
	if negative:
		var good: bool = rows > 0 and differed == rows and fails == 0
		print("%s  negative control: with one tick's input left out of the replay, the hash row failed in %d of %d rows" % ["PASS" if good else "FAIL", differed, rows])
		quit(0 if good else 1)
		return
	print("SKID ROLLBACK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


## The owners' tool forces for the switches that have no setup key; off puts the data back in charge.
var _trenchWas: bool = false


func _switches(on: bool) -> void:
	WorldContact.setSlideOut(on)   # sliding on below 900
	if on:
		WorldTrench._load()
		_trenchWas = WorldTrench._on
	WorldTrench.setOn(on or _trenchWas)
	DirStick.throwForce = 1 if on else -1
	DirHands.setForce(1 if on else -1)
	DirBlast.skidForce = 1 if on else -1


# ------------------------------------------------------------------ one row

## One row. True when the hash row failed, which is what the control must see.
func _case(c: Dictionary, negative: bool) -> bool:
	var spec: Dictionary = c.duplicate()
	var one: Dictionary = _alone(spec)
	if one.is_empty():
		return false
	print("      %s: %s" % [c.what, spec.place])
	for k in range(2):
		var m: Dictionary = one.st[k]
		var why: String = ""
		if m.tried < 0 and (c.has("other") or k != int(c.seat)):
			why = ", NO TRY: " + ("no skid" if m.touch < 0 else ("no dig" if m.dig < 0 else "the dig was over before the try's moment"))
		print("      %s: p%d (PC %d): touch %d, LT down %d, dig %d to %d, slowest %d in it, try %d%s" % [c.what, k + 1, k + 1, m.touch, m.down, m.dig, m.last, int(m.low) if m.last >= 0 else -1, m.tried, why])
	var F: int = one.F
	var seat: int = int(c.seat)   # the thrower's slot; the thrown player's is the other
	var vic: int = 1 - seat
	var two: bool = c.has("other")
	if not negative:
		_named(c, one)
	var S: Array = [_world(spec), _world(spec)]   # [slot 0's PC, slot 1's PC]
	var s: Array = [NetSession.new(S[0], 0, DELAY, 2), NetSession.new(S[1], 1, DELAY, 2)]
	var rec: Array = [_rec(), _rec()]
	var rolls: Array = [[], []]
	for k in range(2):
		var me: NetSession = s[k]
		NetLan.tune(me, null)
		me.hashChecks = false
		var used: Array = me.used   # not the session: a hook that holds its own session is never freed
		var r: Dictionary = rec[k]
		var rl: Array = rolls[k]
		me.beforeTick = func(St: SimState, t: int) -> void:
			_pin(St, t, spec)
			var p: int = int(used[1 - k].get(t, 0))   # the other player's input as this run of tick t has it
			if not r.first.has(t):
				r.first[t] = p
			r.last[t] = p
		me.perturb = func(St: SimState, t: int) -> void:   # after every run of tick t: a re-run's replaces the one before
			if not r.firstSent.has(t):
				r.firstSent[t] = St.fighters[vic].state == "launched"   # ... but this one stays the first run's
			_note(St, t, r)
		me.onRollback = func(back: int, at: int) -> void: rl.append([back, at])
	# the input the control turns rollback off at: [the PC that hears it late, the tick it is for]
	var cuts: Array = []
	if two:
		cuts = [[0, int(one.tried[1])], [1, int(one.tried[0])]]
	elif c.get("during", false) or c.id == "after":   # (a let-go after the skid does nothing, so the control leaves out the release itself)
		cuts = [[vic, int(spec.R)]]
	else:
		cuts = [[seat, int(one.tried[vic])]]
	for f in range(F + LATE + 60):
		var heard: int = f - LATE
		if heard >= DELAY:
			for k in range(2):
				var other: NetSession = s[1 - k]
				if other.hasInput(1 - k, heard):
					if negative and cuts.has([k, heard]):   # the control: this one tick's input is left out of the replay, and this PC keeps what it guessed
						s[k].addInput(1 - k, heard, int(s[k].used[1 - k].get(heard, NetSession.NEUTRAL)), int(s[k].usedW[1 - k].get(heard, 0)))
					else:
						s[k].addInput(1 - k, heard, other.inputFor(1 - k, heard), other.wordFor(1 - k, heard))
		for k in range(2):
			var me: NetSession = s[k]
			if me.frame <= F:
				var mine: Array = one.ins[k].get(me.frame + DELAY, [NetSession.NEUTRAL, 0])
				me.advance(mine[0], mine[1])
	for k in range(2):
		s[k].sync()

	var apart: Array = [-1, -1]   # the first tick each PC's digest is not the one PC's
	for k in range(2):
		for t in range(F + 1):
			if rec[k].dig.get(t, "") != one.rec.dig.get(t, "-"):
				apart[k] = t
				break
	var hashes: Array = [str(SimHash.stateHash(S[0]).gameplay), str(SimHash.stateHash(S[1]).gameplay)]
	var hashGood: bool = hashes[0] == one.hash and hashes[1] == one.hash
	var hashRow: String = "%s: the whole state's hash at tick %d is the one PC's on both (%s)" % [c.what, F, one.hash.left(12)]
	if negative:
		print("%s  %s [the control: this row has to fail]" % ["  ok" if hashGood else "FAIL", hashRow])   # not counted: the verdict asks for it
		print("      %s: the PCs first differ from the one that knew at once at tick %d and %d; hashes %s" % [c.what, apart[0], apart[1], "the same" if hashGood else "differ"])
	else:
		var late: Array = [vic] if not two else [0, 1]   # whose skid is heard late, by the other PC
		var runAgain: Array = []
		var holds: int = 0
		var tries: int = 0
		for d in late:
			var k: int = 1 - d
			var t1: int = 0
			var t2: int = 0
			for t in rec[k].last:
				if t > F:
					continue
				var first: SimIntent = SimIntent.unpack(int(rec[k].first[t]))
				var last: SimIntent = SimIntent.unpack(int(rec[k].last[t]))
				t1 += 1 if last.brakeLetGo and not first.brakeLetGo else 0
				t2 += 1 if last.brakeHeld != first.brakeHeld else 0
			tries += t1
			holds += t2
			runAgain.append(t1)
		ok(not runAgain.is_empty() and not runAgain.has(0), "%s: the other PC had run the try's tick without it and ran it again (%d let-go tick(s) and %d tick(s) of LT's hold changed, over %d rollbacks)" % [
			c.what, tries, holds, rolls[0].size() + rolls[1].size()])
		if c.get("chase", false):   # the thrower's X: the thrown player's PC ran those ticks without it, and again
			var xs: int = 0
			for t in rec[vic].last:
				xs += 1 if t <= F and SimIntent.unpack(int(rec[vic].last[t])).light and not SimIntent.unpack(int(rec[vic].first[t])).light else 0
			ok(xs == 2, "%s: the thrower's two X presses reached the other PC late too, and it ran their ticks again (%d)" % [c.what, xs])
		var off: int = 0
		for t in range(F + 1):
			off += 1 if one.rec.off.get(t, false) else 0
		ok(off > 0, "%s: hands were off a skidding body for %d of the ticks compared" % [c.what, off])
		if c.get("during", false):
			var L: int = int(spec.L)
			var R: int = int(spec.R)
			var b: int = vic   # the thrown player's PC hears the release late
			var covered: Array = []
			for k in range(2):
				covered.append(rolls[k].any(func(r): return r[0] <= L and r[1] > L))
			ok(L - R < LATE and rec[b].firstSent.get(L, true) == false and covered[0] and covered[1],
				"%s: let go at tick %d, sent at tick %d; the thrown player's PC first ran tick %d with nobody sent, and each PC ran the send's tick again" % [c.what, R, L, L])
		ok(apart[0] < 0 and apart[1] < 0, "%s: every tick's digest up to %d is the one PC's on both (first difference %d and %d)" % [c.what, F, apart[0], apart[1]])
		ok(_events(rec[0], F) == _events(one.rec, F) and _events(rec[1], F) == _events(one.rec, F), "%s: the same skid events at the same ticks on both (%d of them)" % [c.what, _events(one.rec, F).size()])
		ok(hashGood, hashRow)
		for k in range(2):
			var n: Dictionary = _counts(rec[k], F)
			ok(n.skids >= (2 if two else 1) and n.digs >= (2 if two else 1), "%s: PC %d saw %d skid(s), %d dig(s), %d let-go event(s), %d get-up(s), %d fall(s)" % [c.what, k + 1, n.skids, n.digs, n.tries, n.ups, n.falls])
	for k in range(2):
		s[k].close()
		SimCore.dispose(S[k])
	return not hashGood


## The rows the one PC's run has to have before the comparison means anything.
func _named(c: Dictionary, one: Dictionary) -> void:
	var seat: int = int(c.seat)
	var vic: int = 1 - seat
	var F: int = one.F
	var ev: Array = _events(one.rec, F)
	var has := func(k: int, text: String, kind: String) -> int:
		for e in ev:
			if e[1] == k and e[2] == text and e[3] == kind:
				return e[0]
		return -1
	var say: PackedStringArray = []
	for e in ev:
		say.append("%d p%d %s%s" % [e[0], e[1] + 1, e[2], "" if e[3] == "" else " " + e[3]])
	print("    %s (%s)" % [c.what, ", ".join(say)])
	match String(c.id):
		"soon":
			ok(has.call(vic, "let_go", "fall") >= 0 and has.call(vic, "fall", "") >= 0, "%s: let go %d ticks after the hands went in: the fall" % [c.what, SOON])
		"time", "throw":
			ok(has.call(vic, "let_go", "up") >= 0 and has.call(vic, "get_up", "") >= 0, "%s: let go under %d: the get-up" % [c.what, int(UP_TRY)])
		"late":
			var dug: int = has.call(vic, "dig_on", "held")
			ok(one.touch[vic] >= 0 and dug >= int(one.touch[vic]) + PRESS_LATE and has.call(vic, "let_go", "up") >= 0, "%s: touch at tick %d, the hands in at %d, and still up" % [c.what, one.touch[vic], dug])
		"after":
			var tried: Array = ev.filter(func(e): return e[1] == vic and (e[2] == "let_go" or e[2] == "get_up" or e[2] == "fall"))
			ok(has.call(vic, "dig_on", "held") >= 0 and tried.is_empty() and int(one.over[vic]) >= 0 and int(one.tried[vic]) > int(one.over[vic]),
				"%s: the skid ended at tick %d with the hands still held, let go at %d: nothing" % [c.what, one.over[vic], one.tried[vic]])
		"both":
			var at: int = 0
			for t in one.rec.two:
				at += 1 if one.rec.two[t] else 0
			ok(has.call(0, "let_go", "fall") >= 0 and has.call(1, "let_go", "up") >= 0 and at > 0, "%s: one falls, one gets up, and both had their hands in together for %d tick(s)" % [c.what, at])


# ------------------------------------------------------------------ one PC that knows at once

## The row played by one PC: {ins: per slot tick -> [first word, second word], rec, hash, F; per slot: tried (the tick of its try), touch (its first
## touch), over (the tick its skid ended, for the let-go after it)}. A throw row is played twice: first with LT never touched, for the release's tick
## (spec.R) and the send's (spec.L).
func _alone(spec: Dictionary) -> Dictionary:
	spec["R"] = MOST
	spec["L"] = -1
	spec["from"] = EARLY
	var S0 := SimCore.createSim()
	SimCore.newMatch(S0, SEED, {"p1": false, "p2": false}, su)
	spec["spots"] = [_spot(S0, 0), _spot(S0, 1)]
	if spec.spots[0].is_empty() or spec.spots[1].is_empty():
		SimCore.dispose(S0)
		ok(false, "%s: saw nothing: no place on this planet for it" % spec.what)
		return {}
	var said: PackedStringArray = []
	for i in range(2 if spec.has("other") else 1):
		var x: float = float(spec.spots[i][0])
		_level(S0, x)   # as the match will have it
		var open: float = _openRun(S0, x)
		said.append("x %.0f going right, %s, %d units (%.0f bh) of open ground ahead, %d wanted" % [x, "the ground made level" if spec.spots[i][3] else "as it lies", int(open), open / BH, int(WANT)])
	spec["place"] = "place: planet %d, %s, generation %d, seed %d: %s" % [int(su.planet), su.planetSize, int(su.planetGen), SEED, "; and ".join(said)]
	SimCore.dispose(S0)
	if not spec.has("other"):
		_play(spec, true)
		if spec.L < 0:
			ok(false, "%s: the throw never sent the rival" % spec.what)
			return {}
		if spec.get("during", false):
			spec.from = int(spec.L) - BEFORE
	return _play(spec, false)


func _play(spec: Dictionary, probe: bool) -> Dictionary:
	var two: bool = spec.has("other")
	var seat: int = int(spec.seat)
	var vic: int = 1 - seat
	spec.L = -1
	spec.R = MOST
	var S: SimState = _world(spec)
	var st: Array = [_state(), _state()]
	var ins: Array = [{}, {}]
	var rec: Dictionary = _rec()
	var end: int = -1
	var F: int = -1
	for t in range(MOST):
		var pk: Array = [[NetSession.NEUTRAL, 0], [NetSession.NEUTRAL, 0]]
		if not two:
			var A = S.fighters[seat]
			if spec.R == MOST and t > HOLD_FROM + 2 and (DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT) and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 if DirBeamMove.strikeOn() else t >= HOLD_FROM + 60):
				spec.R = t
		_pin(S, t, spec)
		if t >= DELAY:
			if two:
				pk[0] = _lt(String(spec.kind), t, S, 0, st[0], spec)
				pk[1] = _lt(String(spec.other), t, S, 1, st[1], spec)
			else:
				pk[seat] = _stick(t, spec)
				if not probe:
					pk[vic] = _lt(String(spec.kind), t, S, vic, st[vic], spec)
		ins[0][t] = pk[0]
		ins[1][t] = pk[1]
		var live: bool = SimCore.step(S, [NetSession.intentOf(pk[0][0], pk[0][1]), NetSession.intentOf(pk[1][0], pk[1][1])])
		_note(S, t, rec)
		for k in range(2):
			if st[k].pending and live and (int(pk[k][0]) >> 42) & 1 == 1:
				st[k].pending = false   # a frozen tick reads no input: the edge goes again on the next, as the input layer keeps it
			if st[k].touch < 0 and S.fighters[k].state == "launched" and S.fighters[k].jContacts > 0:
				st[k].touch = t
		for k in range(2):
			var f = S.fighters[k]
			if f.skd != null and f.skd.dig:
				st[k].last = t
				st[k].low = minf(st[k].low, f.slide)
		for e in S.out.fx:
			if String(e.type) == "skid" and String(e.text) == "dig_on" and st[int(e.actor)].dig < 0:
				st[int(e.actor)].dig = t
		S.out.fx.clear()
		S.out.feed.clear()
		var sent: bool = S.fighters[0].state == "launched" or S.fighters[1].state == "launched"
		if not two and spec.L < 0 and S.fighters[vic].state == "launched":
			spec.L = t
		if (two or spec.L >= 0) and not sent and end < 0:
			end = t
		if end >= 0 and t >= end + AFTER:
			F = t
			break
		if not two and spec.R < MOST and spec.L < 0 and t > spec.R + 200:
			break
	var out: Dictionary = {}
	if F >= 0:
		out = {"st": st, "ins": ins, "rec": rec, "hash": str(SimHash.stateHash(S).gameplay), "F": F, "tried": [st[0].tried, st[1].tried], "touch": [st[0].touch, st[1].touch], "over": [st[0].over, st[1].over]}
	elif not probe:
		ok(false, "%s: the skid had not ended by tick %d" % [spec.what, MOST])
	SimCore.dispose(S)
	return out


func _state() -> Dictionary:
	return {"touch": -1, "dig": -1, "tried": -1, "over": -1, "pending": false, "down": -1, "last": -1, "low": 1.0e9}


## What a player does with LT on tick t: [first word, second word]. Reads the match as it stands after tick t - 1.
func _lt(kind: String, t: int, S: SimState, k: int, st: Dictionary, spec: Dictionary) -> Array:
	var f = S.fighters[k]
	var i := SimIntent.new()
	var held: bool = t >= int(spec.from)
	var digging: bool = f.skd != null and f.skd.dig
	var try_now: bool = false
	var free: bool = st.tried < 0
	match kind:
		"soon":
			try_now = free and digging and st.dig >= 0 and t >= st.dig + SOON
		"time":
			try_now = free and digging and f.slide > 0.0 and f.slide < UP_TRY and not (f.tumbleT >= 0 and f.slide >= 600.0)
		"late":
			held = st.touch >= 0 and t >= st.touch + PRESS_LATE
			try_now = free and digging and f.slide > 0.0 and f.slide < UP_TRY and not (f.tumbleT >= 0 and f.slide >= 600.0)
		"after":
			if st.touch >= 0 and f.state != "launched" and st.over < 0:
				st.over = t
			try_now = free and st.over >= 0 and t >= st.over + 3
	if try_now:
		st.tried = t
		st.pending = true
	if st.tried >= 0:
		# too soon: held again two ticks on, to the end (the fall's flat time, then the hands go back in); the others let the button be
		held = kind == "soon" and t >= st.tried + 2
	if st.pending:
		held = false
		i.brakeLetGo = true
	if held and st.down < 0:
		st.down = t
	i.brakeHeld = held
	i.stanceMask = 8 if held else 0
	return [SimIntent.pack(i), SimIntent.pack2(i)]


## The thrower's inputs for tick t: the stick toward the rival from HOLD_FROM until the release (spec.R); on the chase row, X twice after the send.
func _stick(t: int, spec: Dictionary) -> Array:
	var i := SimIntent.new()
	var R: int = int(spec.R)
	if t >= HOLD_FROM and t <= R:
		i.rsDir = SimStrikeRead.RIGHT if float(spec.spots[0][1]) > 0.0 else SimStrikeRead.LEFT
		i.rsLevel = 3 if t >= HOLD_FROM + 60 or t == R else 0
		i.rsStart = t == HOLD_FROM
		i.rsHeld = t < R
		i.rsRelease = t == R
	if spec.get("chase", false) and int(spec.L) >= 0:
		i.light = t == int(spec.L) + 5 or t == int(spec.L) + 25
	return [SimIntent.pack(i), SimIntent.pack2(i)]


# ------------------------------------------------------------------ the match

## A throw row: the two standing where the throw row puts them, the thrower a body and a quarter short of the rival. The row with both: each already
## skidding on a stretch of its own, one touch behind them (sim/core/tools/skid_check.gd's way of putting one there).
func _world(spec: Dictionary) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, SEED, {"p1": false, "p2": false}, su)
	for f in S.fighters:
		f.ai = null
		f.hp = 100000.0
		f.ki = 100.0
		f.tier = float(spec.tier)
	var seat: int = int(spec.seat)
	_level(S, float(spec.spots[0][0]))
	S.dirS.cool = 0.0   # the match's opening pause: no send of a real match comes that early, and it would hold the skid's third wait (the thrower free)
	if spec.has("other"):
		_level(S, float(spec.spots[1][0]))
		for k in range(2):
			var f = S.fighters[k]
			var x: float = float(spec.spots[k][0])
			var way: float = float(spec.spots[k][1])
			var speed: float = float(spec.speeds[k])
			f.z = 0.0
			f.zT = 0.0
			f.launchBy = f   # sent by nobody else, so neither skid waits for a thrower to be free (SimSkid._throwerFree)
			f.launchT = 1.0
			f.launchPower = 1.0
			f.launchTier = float(spec.tier)
			f.launchSpecial = false
			f.slideFeet = false
			f.state = "launched"
			f.x = x
			f.y = WorldTerrain.groundY(S, x)
			f.vx = speed * way
			f.vy = 0.0
			f.slide = speed
			f.tumbleT = -1
			f.bounces = 0.0
			f.jContacts = 1
			f.jT = 0
			f.jV0 = speed
			f.jLips = 0
			f.hopped = false
			f.stateT = 0.0
			f.slideE = 0.0
			f.slideX0 = x
			f.slideD = 0.0
			f.slideAcc = 0.0
			f.slideEvt = WorldCollateral.beginEvent(S, "slide", f)   # as the first touch opens it: hands off reads it for "has skidded" (DirHands._skids)
			f.slideDmg = 0.0
			f.launchN += 1
		return S
	var A = S.fighters[seat]
	var D = S.fighters[1 - seat]
	D.x = float(spec.spots[0][0])
	D.y = WorldTerrain.groundY(S, D.x)
	A.x = SimWrap.wrap(D.x - float(spec.spots[0][1]) * 95.0)
	A.y = D.y
	return S


## The two held where they stand until the send (Encounter's way, ground_throw_check.gd): a function of the state and the tick alone, so a tick run
## again does it again.
func _pin(S: SimState, t: int, spec: Dictionary) -> void:
	if spec.has("other"):
		return
	var A = S.fighters[int(spec.seat)]
	var D = S.fighters[1 - int(spec.seat)]
	if D.state == "launched" or (int(spec.L) >= 0 and t > int(spec.L)):
		return
	D.x = float(spec.spots[0][0])
	D.y = WorldTerrain.groundY(S, D.x)
	D.vx = 0.0
	D.vy = 0.0
	A.vx = 0.0
	A.vy = 0.0
	A.ki = 100.0


## The stretch from four columns behind x made level (the deform layer, as a crater would dig it; sim/core/tools/skid_check.gd's way).
func _level(S: SimState, x: float) -> void:
	var s0: int = int(floor(x / SimConst.COL)) - 4
	var h: float = 1.0e9
	for k in range(-8, LONG + 2):
		h = minf(h, WorldTerrain.groundY(S, float(posmod(s0 + k, SimConst.NC)) * SimConst.COL))
	for k in range(-8, LONG + 2):
		var i: int = posmod(s0 + k, SimConst.NC)
		S.deform[i] += h - WorldTerrain.groundY(S, float(i) * SimConst.COL)


## [x, the way, the ground's height, made level]: open flat ground with no building on the line (Encounter's test) as it lies; where this ground has no
## stretch flat enough, the least uneven stretch with no building and no water as far as the flat test reaches, those clear all the way _level goes
## first (it flattens them, as it does the others). `skip` takes the next place along. [] when the planet has none.
func _spot(S: SimState, skip: int) -> Array:
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	var last: float = -1.0e9
	var found: int = 0
	var flat: Array = []   # the places found as the ground lies
	for i in range(int(SimConst.W / 80.0)):
		var x: float = SimWrap.wrap(float(i) * 80.0)
		if absf(SimWrap.sdx(last, x)) <= 6000.0:
			continue
		if not WorldStructures.along(S, SimWrap.wrap(x - 300.0), SimWrap.wrap(x + 3500.0), 10.0).is_empty():
			continue
		var good: bool = true
		for k in range(-4, 108):
			var xk: float = SimWrap.wrap(x + 32.0 * float(k))
			var g: float = WorldTerrain.groundY(S, xk)
			if WorldTerrain.seaAt(S, xk) or WorldWater.surfaceAt(S, xk) > g + 1.0 or absf(g - WorldTerrain.groundY(S, SimWrap.wrap(xk - 256.0))) > steep:
				good = false
				break
		if not good or _opens(S, x) < WANT:
			continue
		last = x
		found += 1
		flat.append(x)
		if found > skip:
			return [x, 1.0, WorldTerrain.groundY(S, x), false]
	var n: int = SimConst.NC
	var hs := PackedFloat64Array()
	var blocked := PackedByteArray()
	hs.resize(n)
	blocked.resize(n)
	blocked.fill(0)
	for i in range(n):
		var x: float = float(i) * SimConst.COL
		var y: float = WorldTerrain.groundY(S, x)
		hs[i] = y
		blocked[i] = 1 if WorldTerrain.seaAt(S, x) or WorldWater.surfaceAt(S, x) > y + 1.0 else 0
	for b in S.buildings:
		if b.alive:
			var half: float = SimBox.halfX(b) + 40.0
			for i in range(int(floor((b.x - half) / SimConst.COL)), int(ceil((b.x + half) / SimConst.COL)) + 1):
				blocked[posmod(i, n)] = 1
	var list: Array = []
	for c in range(0, n, 4):
		var lo: float = 1.0e9
		var hi: float = -1.0e9
		var end: int = -13   # the last column that is clear
		for k in range(-12, LONG + 3):
			var i: int = posmod(c + k, n)
			if blocked[i] != 0:
				break
			lo = minf(lo, hs[i])
			hi = maxf(hi, hs[i])
			end = k
		if end >= 112:   # 3,584 units: what the flat test asks to be clear
			list.append([hi - lo + (0.0 if end >= LONG + 2 else 1.0e9), c])
	list.sort_custom(func(a, b): return a[0] < b[0] or (a[0] == b[0] and a[1] < b[1]))
	var taken: Array = flat.duplicate()   # a levelled place keeps off the ones found as they lie, too
	var want: int = skip - found
	for p in list:
		var x: float = float(p[1]) * SimConst.COL
		if taken.any(func(t): return absf(SimWrap.sdx(t, x)) <= 6000.0) or _opens(S, x) < WANT:
			continue
		taken.append(x)
		if taken.size() - flat.size() > want:
			return [x, 1.0, WorldTerrain.groundY(S, x), true]
	return []


## How far the ground will be open once levelled, the world left as it was.
func _opens(S: SimState, x: float) -> float:
	var was: PackedFloat32Array = S.deform.duplicate()
	_level(S, x)
	var r: float = _openRun(S, x)
	S.deform = was
	return r


## How far the ground stays open ahead of x, in units: no house, no water and no 256 units steeper than 16 degrees. Counted to SHOW steps of 32.
func _openRun(S: SimState, x: float) -> float:
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	for k in range(SHOW):
		var xk: float = SimWrap.wrap(x + 32.0 * float(k))
		var g: float = WorldTerrain.groundY(S, xk)
		if WorldTerrain.seaAt(S, xk) or WorldWater.surfaceAt(S, xk) > g + 1.0 or not WorldStructures.along(S, xk, xk, 10.0).is_empty() or absf(g - WorldTerrain.groundY(S, SimWrap.wrap(xk - 256.0))) > steep:
			return 32.0 * float(k)
	return 32.0 * float(SHOW)


# ------------------------------------------------------------------ what a tick left

func _rec() -> Dictionary:
	return {"dig": {}, "ev": {}, "sk": {}, "two": {}, "off": {}, "first": {}, "last": {}, "firstSent": {}}


func _note(S: SimState, t: int, rec: Dictionary) -> void:
	rec.dig[t] = NetDesync.digest(S)
	var ev: Array = []
	for e in S.out.fx:
		if String(e.type) == "skid":
			ev.append([t, int(e.actor), String(e.text), String(e.kind)])
	rec.ev[t] = ev
	var sk: Array = []
	var digging: int = 0
	for k in range(2):
		var f = S.fighters[k]
		if f.skd != null and f.skd.at >= 0 and f.state == "launched":
			sk.append("%d:%d" % [k, f.launchN])
		digging += 1 if f.skd != null and f.skd.dig else 0
	rec.sk[t] = sk
	rec.two[t] = digging == 2
	rec.off[t] = DirHands.off(S, S.fighters[0]) or DirHands.off(S, S.fighters[1])


## The skid events up to tick F, in order.
func _events(rec: Dictionary, F: int) -> Array:
	var out: Array = []
	for t in range(F + 1):
		out.append_array(rec.ev.get(t, []))
	return out


func _counts(rec: Dictionary, F: int) -> Dictionary:
	var sk: Dictionary = {}
	for t in range(F + 1):
		for x in rec.sk.get(t, []):
			sk[x] = true
	var n: Dictionary = {"skids": sk.size(), "digs": 0, "tries": 0, "ups": 0, "falls": 0}
	for e in _events(rec, F):
		n.digs += 1 if e[2] == "dig_on" else 0
		n.tries += 1 if e[2] == "let_go" else 0
		n.ups += 1 if e[2] == "get_up" else 0
		n.falls += 1 if e[2] == "fall" else 0
	return n


# ------------------------------------------------------------------ what it costs

const ROUNDS: int = 20
const EACH: int = 25   # re-runs timed per round, per side

## The saved state's size and the time of one re-run (restore the save, run LATE ticks, saving every second one as the LAN game does), with the skid's
## switches off (before) and on (after). The two sides take turns, so that a busy PC weighs on both alike. The first window is one in which the two
## sides are the same match (both skidding, no dig yet): what the switches themselves cost. The others are over digs and tries, where the matches differ.
func _cost() -> void:
	for w in [["both", -1, "before any dig, the same match on both sides"], ["both", 1, "over the digs and tries"], ["time", 1, "over the dig and the try"]]:
		var c: Dictionary = {}
		for x in CASES:
			if x.id == w[0]:
				c = x
		su["skid"] = true   # the row's inputs come from a match with the ways out on (the last window's timing may have left them off)
		_switches(true)
		var spec: Dictionary = c.duplicate()
		var one: Dictionary = _alone(spec)
		if one.is_empty():
			continue
		var tried: int = int(one.tried[1 - int(c.seat)])
		var at: int = 8 if int(w[1]) < 0 else tried - LATE + 2
		ok(int(w[1]) < 0 or tried > LATE, "%s: the try the window is set on was seen (tick %d)" % [c.what, tried])
		var side: Array = []
		for on in [false, true]:
			su["skid"] = on
			_switches(on)
			DirStick.throwForce = 1   # the throw is in both: only the skid's ways out differ
			var S: SimState = _world(spec)
			var start: int = int(NetSnapshot.measure(S).bytes)
			for t in range(at):
				_tick(S, t, spec, one)
			var sliding: int = 0
			var digging: int = 0
			for f in S.fighters:
				sliding += 1 if f.state == "launched" and f.slide > 0.0 else 0
				digging += 1 if f.skd != null and f.skd.dig else 0
			side.append({"on": on, "S": S, "snap": NetSnapshot.take(S), "start": start, "bytes": int(NetSnapshot.measure(S).bytes), "us": PackedInt32Array(), "sliding": sliding, "digging": digging})
		for r in range(ROUNDS):
			for i in range(2):
				var d: Dictionary = side[(i + r) % 2]
				su["skid"] = d.on
				_switches(d.on)
				DirStick.throwForce = 1
				var S: SimState = d.S
				for n in range(EACH):
					var t0: int = Time.get_ticks_usec()
					NetSnapshot.restore(S, d.snap)
					for t in range(at, at + LATE):
						if t > at and (t - at) % 2 == 0:
							NetSnapshot.take(S)
						_tick(S, t, spec, one)
					d.us.append(Time.get_ticks_usec() - t0)
		for d in side:
			var us: PackedInt32Array = d.us
			us.sort()
			ok(us.size() == ROUNDS * EACH, "%s, %s, ticks %d to %d, ways out %s: saved state %d bytes at the start and %d at tick %d (%d sliding, %d digging there); a re-run: median %.2f ms, p25 %.2f, p90 %.2f over %d" % [
				c.what, w[2], at, at + LATE - 1, "on " if d.on else "off", d.start, d.bytes, at, d.sliding, d.digging, us[us.size() / 2] / 1000.0, us[us.size() / 4] / 1000.0, us[us.size() * 9 / 10] / 1000.0, us.size()])
			SimCore.dispose(d.S)


## Tick t of a row from its recorded inputs.
func _tick(S: SimState, t: int, spec: Dictionary, one: Dictionary) -> void:
	_pin(S, t, spec)
	var a: Array = one.ins[0].get(t, [NetSession.NEUTRAL, 0])
	var b: Array = one.ins[1].get(t, [NetSession.NEUTRAL, 0])
	SimCore.step(S, [NetSession.intentOf(a[0], a[1]), NetSession.intentOf(b[0], b[1])])
	S.out.fx.clear()
	S.out.feed.clear()
