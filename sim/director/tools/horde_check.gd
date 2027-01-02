extends SceneTree
## The horde (docs/ep/proposals/horde-trial-design.md section 8.1; Encounter's trial check, ported by Simulation 2026-12-06): godot --headless --path . --script res://sim/director/tools/horde_check.gd
## T1: the switch off leaves a match as it was; on, five slots, the seats and the places, away bodies parked and inert, two runs one hash.
## T6: a heavy's fall is sent by the launch planner, through a building in the blow's cone, with keyed draws.
## T7: no rush homes on a body that has gone (felled, away, or a seat let go), and a lunge winding up at a body that falls never flies.
## T8: a lunge is paced by distance at the lunge's speed, and stops once its body is beyond the lunge's reach.
## T9: X pressed from 58 to 250 units: the seat moves on every tick up to the blow's, evenly, and arrives at contact.
## T10: the stick's beam is refused with one cue on its tick.
## T11: late in a run (the clock moved on), X still lands on its tick.
## T12: a seat coming back is never inside the ground.
## T13 to T15, the kept target (the target spec's step 1; interrupts.json target, off on main): T13 each surprise case S1 to S8 and S13 on a staged
## scene, the switch on (the fix) against off (the control: today's surprise), and the rule's other rows; T14 seeded runs: 0 target changes from
## any cause besides pointing, a fall, the leash or escape, every change said (the switch off is the control), and the mash re-read; T15 the
## switch off writes no target state, and the target's integers sit past every other block.
## T16, hold to go (the target spec's step 5; interrupts.json target.hold, off on main): Game Design's six conditions on staged scenes, each
## against a control (the hold off, a tap, a short hold, or letting go blind), the no-target take, the far cone and the leash; seeded runs with
## holds: 0 chase ticks without the attack held, flights only at the flier's own target and never faster than flat out, 0 holds that go nowhere,
## 0 unexplained target changes; and the hold's integers sized only with it on.
## The switches (Encounter, 2026-12-12, horde-check-on): a row about a switch sets that switch itself, on and off; every other row plays in the
## data's own state, and each section starts from it (_own). So it passes on main's data and with Orb's trial switches on in the data. On such a
## tree run it with -- --trial: it then first checks that every row of tools/trial-switches.json, and Pile-On itself, is on in the data.
## T36: bodies felled in the air, by every blow and blast, fall flight off and on, land or go away within 300 ticks (Orb's playtest item 15).
## T37 (rulings-2026-12-20.md section 3): a blow that doesn't fell knocks its body away along its line, by weight, at a rise of its own (a face button a
## little, the stick up or down), and it keeps its height through the reel; a shot knocks along its shooter's line; off, it stands still as before.
## T38 (section 1): toughness by kind and wave (two players x twoMul, at most twice by wave), and a bruiser's guard from guard.fromWave, the second wave since 27 December (a front blow half).
## T39 (section 2, Combat's hard rule): the juggle's piece picker never throws one of the last two pieces a seat threw at a body, never comes up
## empty, and takes Animation's slam first; the four pools by fighter are shaped so it can't (juggle pools 3 or more, slam pools apart from them).
## T40 (section 2, the juggle on: S.jugOn): a spent toughness breaks the body (a light in the air sends it at the table's rise and speed, a light on
## the ground pops it, B launches it; horde_break says who); catches carry it on at 0.85 a re-hit with no rise after a rise; the cap's next catch
## slams; B slams (the press says so); a landing that wasn't a slam opens the ground window, its hops, then down; down only at the end.
## T41 (section 2, the juggle on, seeded): two seats fight a Pile-On run (X, Y, B and the stick in turn): no broken body throws a blow, none
## is still up when its wave ends, no juggle passes its cap, none lasts past 12 s; breaks, catches, slams and downs reported.
## T43 (Animation's ask, 20 December: the pose and the sound never lie): two seeded two-seat runs with the juggle on. Each press that says "slam"
## ends in that seat's slam or a spoiling pack blow (or the run's end), no seat's slam comes from a press that said otherwise, and the piece read
## at each press at a broken body (pressPiece) is the one the picker recorded for that seat and body. A press on the very tick its body goes
## down is said apart: the body's record goes with it, so it must be empty, and that blow must land on nobody. Both that press and two seats at
## one body in one tick (one blow breaks it as the other is pressed: no juggle move yet) are staged first.
## T44 (section 5, charge.enabled): off, B is thrown at its press; on, B and the stick's strike are held and thrown at their release, their
## level by the ladder (12, 28 and 46 live ticks), the fight's price paid then, the worth by level (6, 9, 12; a tap 6, a quick strike 2.5); a pack
## blow that lands spoils a hold at no cost, and one in a charged blow's wind-up leaves its level with no other blow; with charge.landsOnRelease a
## charged blow lands a fight's landTicks after the release; with charge.shrugsLight one hit from a fodder or a speedster after the first flash doesn't spoil it; a heavy break launches at plannerShare by level.
## T45 (section 2's ceiling): a broken body's sends rise only under juggle.ceilingBh above where it broke or last touched the ground; at or over it
## a send keeps its speed and goes level, an up strike's too. Staged, and QA's read on two seeded two-seat runs: sends that rise from over it, 0.
## T46 (section 5, beams.enabled, with the beam in space): off, the stick's beam is refused in Pile-On; on, its column touches each pack body on
## its line once (2 x its stage), never the partner standing in it; a body it breaks is sent along its line; a pack blow spoils its charge (no
## ki); and RB with the stick, held and let go, fires one in Pile-On.
## T47 (auto-target off, rulings-2026-12-19 section 8.4, SimIntent.targetManual; the kept target on): a fall leaves nobody, said; a press with no
## target swings at the air; pointing and a kept target in reach still pick; past the reach no enemy on you is taken; a kept press whose body
## fell is dropped, said, with no step. Each against auto-target on (the control).
## T42 (section 4, the host's waves): for each count 1 to 12, its waves' rows (a short run spread over the rows, its last the last row's mix;
## a long run climbing past them), the run's end after that many waves, the backstop at capPerWave a wave; the default; off, as today.
## T50 (section 2a, "Harder for two"): with two players, both up, a pack blow's damage goes by the run's waves (pack.twoPlayers.damageByWaves), and
## is the plain blow's from four waves up, for one player, and for a second blow on the very tick one goes down; a two-wave run's last bruisers guard.
## -- --only=t8,t20 runs those sections alone.

const SECTIONS: Array = ["t1", "t2", "t3", "t5", "t6", "t7", "t8", "t9", "t10", "t11", "t12", "t13", "t14", "t15", "t16", "t17", "t18", "t19", "t20", "t21", "t22", "t23", "t24", "t25", "t26", "t27", "t28", "t29", "t30", "t31", "t32", "t33", "t34", "t35", "t36", "t37", "t38", "t39", "t40", "t41", "t42", "t43", "t44", "t45", "t46", "t47", "t48", "t49", "t50"]

var fails: int = 0
var checks: int = 0
var trial: bool = false    # -- --trial: the tree has Orb's trial switches on in its data
var own: Dictionary = {}   # the data's own switches (_ownRead), put back before every section
var t30Seeds: Array = []    # -- --t30seeds=1-32: T30's matches alone over these seeds, each judged by itself, its sizes printed (a third of the nightly's 96)
var t30Sum: Array = []      # -- --t30sum=<file>,<file>,<file>: the batch of all 96 matches, from what the three parts printed (the nightly's last job)
const T30_WIDE: int = 96        # the nightly's matches: seeds 1 to 96
const T30_LATE_MOST: int = 8    # of the 96: the most matches that may have a rest swing still turning at the next wave. 4 on 2026-12-25 (seeds 24, 42, 74, 85), Encounter's to mend after the copy
const T30_LATE: String = "not at rest 2 s before the wave"
const T30_SIZE: Array = [45.0, 135.0]   # a rest turn's smallest and biggest size (Game Design), whatever the data says while a control runs
const T30_TIGHT_MOST: int = 20   # over the night's 96: at most 1 rest in this many may go without a turn for want of room (the Executive Producer, 28 December)
var t30Narrow: bool = false   # -- --t30-narrow: T30's negative control (rest sizes 45 to 60 only: its batch row must fail)


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


## The data's own switches, read before anything is set; and put back.
func _ownRead() -> void:
	own = {"roof": WorldBrunt.roofOn(), "pack": WorldBrunt.packLandOn(), "target": bool(DirInterrupt.data().target.enabled), "hold": bool(DirInterrupt.data().target.hold.enabled), "flurry": bool(SimHorde.data().blow.flurry.enabled)}
	own["far"] = SimHorde.data().play.get("farFlatOut", false) == true
	own["ease"] = int(SimHorde.data().play.get("entryEaseTicks", 0))
	own["rear"] = DirHorde.rearOn()


func _own() -> void:
	SimHorde.data().blow.flurry.enabled = own.flurry
	SimHorde.data().play["farFlatOut"] = own.far
	SimHorde.data().play["entryEaseTicks"] = own.ease
	if SimHorde.data().play.has("rear"):
		SimHorde.data().play.rear["enabled"] = own.rear
	WorldBrunt.setRoof(own.roof)
	WorldBrunt.setPackLand(own.pack)
	_tOn(own.target)
	_hOn(own.hold)
	DirHorde.setKnockForce(-1)
	DirHorde.setToughForce(-1)
	DirHorde.setChargeForce(-1)
	DirHorde.setBeamsForce(-1)


## Milestone NP's switches (Game Design, rulings-2026-12-20: toughByWave, juggle, knock, charge, beams, energyOnFall, and section 4's host waves, play.hostWaves), off for the sections
## written before them, and auto-target off's T47 (PRE_NP): those rows test other features, and say so. Orb's state turns NP on (the trial rows of 20 December); T14
## and T16's invariants (no target change unexplained, no hold that goes nowhere) run with it as the state has it, and NP's own rows set
## their own. Off in the data as well as by the forces, so a section's own _own() keeps them off. false puts back the data's.
const PRE_NP: Array = ["t1", "t2", "t3", "t5", "t6", "t7", "t8", "t9", "t10", "t11", "t12", "t13", "t15", "t17", "t18", "t19", "t20", "t21", "t22", "t24", "t25", "t26", "t27", "t28", "t29", "t30", "t31", "t32", "t33", "t34", "t35", "t36", "t47"]   # (T23 runs with NP's switches: the flurry stops at the break, rulings-2026-12-20 section 2)
## The sections about the juggle's one slam, written before the finish was aimed (rulings-2026-12-20 section 2a; its own rows are finish_check.gd's): they run
## with juggle.finish off, whatever the data says. T14, T16, T23, T41 and T42's whole matches run as the data has it.
const PRE_FINISH: Array = ["t40", "t43", "t44", "t45", "t46", "t48", "t49"]
## The sections whose rows say a hit spoils what the player is doing, written before horde.json spoils (docs/design/swarm.md section 3): they run with it off, whatever the data says. Its own
## rows are spoils_check.gd's.
const PRE_SPOILS: Array = ["t16", "t43", "t44", "t46"]
var npOwn: Dictionary = {}


## True when the body the fighter faced (k) is broken and past the leash: the hold's take turns to the nearest in the fight instead (DirHorde._holdStep). Read as the take read it: a flight that
## starts on this tick (started) has made its first step since, which can bring k back inside the leash (seed 5, tick 3983, 28 December).
func _pastLeashBroken(S: SimState, s: int, k: int, started: bool) -> bool:
	if k < 0 or k >= S.fighters.size():
		return false
	var A = S.fighters[s]
	var M = S.fighters[k]
	var lsh: float = float(DirInterrupt.data().target.leashBh) * DirBands.BH
	var was: float = _gapAtLeash(S, A, M, started)
	if DirHorde.broken(M) and was > lsh:
		print("  T16 read: a hold's take with p%d broken and let go: %.2f bh off as it chose, %.2f after the flight's first step (the leash %.0f)" % [k, was / DirBands.BH, DirBands.dist(A, M) / DirBands.BH, lsh / DirBands.BH])
	return DirHorde.broken(M) and was > lsh


## True when body k is broken and between its hit windows (DirHorde._gone): a press reads its seat as having no live target (DirHorde._live),
## so the press takes one as from nobody (steps 3 and 4), said "press"; the target itself stays until the body is down (DirHorde._hold).
func _between(S: SimState, k: int) -> bool:
	if k < 0 or k >= S.fighters.size():
		return false
	var M = S.fighters[k]
	return DirHorde.broken(M) and DirHorde._gone(M)


## True when seat s let a held B or stick strike go this tick (section 5's charge: the press is thrown, and picks its body, at its release).
func _released(S: SimState, s: int) -> bool:
	for e in S.out.fx:
		if e.type == "cue" and int(e.actor) == s and String(e.kind) == "horde_charge" and String(e.text) == "release":
			return true
	return false


## True when the seat's mark went from place `from` to flight slot `to` because its body broke and was carried there this tick (the juggle
## with fall flight on: SimHorde.carry): the same enemy under a new number, not a change of target.
func _carried(S: SimState, from: int, to: int) -> bool:
	if to < 0 or from < 0 or not SimHorde.isFlight(to) or SimHorde.isFlight(from):
		return false
	var M = S.fighters[to]
	return DirHorde.broken(M) and absi((DirHorde._tg(M, DirHorde.T_J0) - 1) - S.tick) <= 1


func _npOff(off: bool) -> void:
	var d: Dictionary = SimHorde.data()
	if npOwn.is_empty():
		for key in ["toughByWave", "juggle", "knock", "charge", "beams", "energyOnFall"]:
			if d.get(key) is Dictionary:
				npOwn[key] = d[key].get("enabled", false)
		if d.get("play") is Dictionary:
			npOwn["play.hostWaves"] = d.play.get("hostWaves", false)   # the seventh: the host sets the waves (section 4), on in Orb's state since its row
	for key in npOwn:
		if key == "play.hostWaves":
			d.play["hostWaves"] = false if off else npOwn[key]   # (read at each match's setup: a section written before it runs the list's eight waves and cap.seconds)
			continue
		d[key]["enabled"] = false if off else npOwn[key]   # (in the data, as Orb's state has them; a section's own _own() resets the forces, which then read it)
	if d.get("juggle") is Dictionary:
		SimHorde.jugOn_ = bool(d.juggle.enabled)   # (the setup's slot count reads it)
	var v: int = 0 if off else -1
	DirHorde.setKnockForce(v)
	DirHorde.setToughForce(v)
	DirHorde.setChargeForce(v)
	DirHorde.setBeamsForce(v)


## The shown list and the down's grace off while a row measures the target's block (their own slots sit past every other; T23, T31 to T34
## and T35 check them): the tips', the lens's and the grace's forces at 0, and false puts back the data's. In Orb's state they're on.
func _showOff(off: bool) -> void:
	DirSwing.setTipForce(0 if off else -1)
	DirSwing.setLensForce(0 if off else -1)
	DirHorde.setGraceForce(0 if off else -1)


## A horde match's slots with the data's own flight switch: the seats and the places, five; with it on, two flight slots a seat more, nine.
func _slots() -> int:
	return 9 if SimHorde.flightsFor({}) > 0 else 5


## --trial: every key of every row in tools/trial-switches.json holds its `to` in this tree's data, and Pile-On is on in it: a run that is to
## cover Orb's state never passes on main's.
func _trialState() -> void:
	print("-- the data's state: Orb's trial switches")
	var doc = JSON.parse_string(FileAccess.get_file_as_string("res://tools/trial-switches.json"))
	var rows: Array = doc.rows if doc is Dictionary and doc.get("rows") is Array else []
	var keys: int = 0
	var wrong: Array = []
	var mine: Array = []   # tools/copy-list.txt: the next copy's own rows (orb-state.mjs --as-copy); not there: every row
	if FileAccess.file_exists("res://tools/copy-list.txt"):
		for line in FileAccess.get_file_as_string("res://tools/copy-list.txt").split("\n"):
			var id: String = line.get_slice("#", 0).strip_edges()
			if id != "":
				mine.append(id)
	var held: Dictionary = {}
	var left: int = 0
	for listed in [true, false]:
		for row in rows:
			if (mine.is_empty() or mine.has(String(row.id))) != listed:
				continue
			left += 0 if listed else 1
			for k in [row] + (row.get("more", []) as Array):
				var key: String = "%s %s" % [String(k.get("file", row.file)), ".".join(PackedStringArray(k.path))]
				var at = JSON.parse_string(FileAccess.get_file_as_string("res://" + String(k.get("file", row.file))))
				for part in k.path:
					at = at.get(part) if at is Dictionary else null
				if listed:
					held[key] = true
					keys += 1
					if str(at) != str(k.to):
						wrong.append("%s %s is %s" % [String(row.id), key, str(at)])
				elif str(at) == str(k.to) and not held.has(key):
					wrong.append("%s %s is on, and the copy's list does not name it" % [String(row.id), key])
	if not mine.is_empty():
		print("   the copy's list: %d rows left out" % left)
	ok(keys > 0 and wrong.is_empty() and SimHorde.enabled(), "--trial: every key of the trial list is on in the data (%d keys, %d not: %s), and Pile-On too (%s)" % [keys, wrong.size(), ", ".join(PackedStringArray(wrong)), str(SimHorde.enabled())])


func _horde(seed: int = 5, two: bool = false, more: Dictionary = {}) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}
	su.merge(more, true)
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	return S


## A scripted pad: moves, taps light, sometimes heavy, sometimes dodges; the same every run.
func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mx = 1.0 if (t / 90) % 2 == 0 else -1.0
	i.light = t % 17 == 0
	i.heavy = t % 61 == 0
	i.dodge = t % 97 == 0
	return i


func _run(S: SimState, ticks: int, every: int = 60) -> Array:
	var hs: Array = []
	for t in range(ticks):
		SimCore.step(S, [_pad(t), null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		if t % every == every - 1:
			hs.append(SimHash.stateHash(S).gameplay)
	return hs


func _t1() -> void:
	print("-- T1: the state, the slots, the hash")
	ok(SimHorde.errors().is_empty(), "the data loads with no error %s" % str(SimHorde.errors()))
	ok(SimHorde.enabled() == trial, "the data's switch is %s" % ("on (--trial)" if trial else "off"))
	# the switch off: a match as it was; a setup that says nothing takes the data's
	var S0 := SimCore.createSim()
	SimCore.newMatch(S0, 5, {"p1": false, "p2": true}, {"horde": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3})
	ok(not S0.hordeOn and S0.horde == null and S0.fighters.size() == 2 and S0.fighters[0].hd == null, "switch off: no horde state, two fighters")
	var Sd := SimCore.createSim()
	SimCore.newMatch(Sd, 5, {"p1": false, "p2": true}, {"intro": false, "planet": 7, "touch": 2, "planetGen": 3})
	ok(Sd.hordeOn == SimHorde.enabled() and Sd.fighters.size() == (_slots() if SimHorde.enabled() else 2), "a setup that says nothing takes the data's switch (%s, %d fighters)" % [str(Sd.hordeOn), Sd.fighters.size()])
	SimCore.dispose(Sd)
	var dOff: String = SimReplay.dataHash({"horde": false})
	var dOn: String = SimReplay.dataHash({"horde": true})
	ok(dOff != dOn and SimReplay.dataHash({}) == (dOn if SimHorde.enabled() else dOff), "the file is in a replay's data hash only with the horde on")
	# the switch on: five slots with flight off, nine with it on (two flight slots a seat)
	var sizes: Array = []
	for fl in [false, true]:
		var Sz := _horde(5, false, {"hordeFlight": fl})
		sizes.append(Sz.fighters.size())
		SimCore.dispose(Sz)
	var S := _horde()
	ok(S.hordeOn and S.horde != null and sizes == [5, 9] and S.fighters.size() == _slots(), "switch on: the run and five slots, nine with flight on %s; with the data's own flight switch %d" % [str(sizes), S.fighters.size()])
	var a = S.fighters[0]
	var seat2 = S.fighters[1]
	ok(a.hd.kind == 0 and a.hd.phase == 2 and not a.out and a.hd.was == 1, "seat 0, a pad: in the fight")
	ok(seat2.hd.kind == 0 and seat2.out, "seat 1, nobody on it: away")
	var parked: bool = true
	for k in range(2, 5):
		var f = S.fighters[k]
		parked = parked and f.hd.kind == 1 and f.out and f.ai != null and absf(f.y - SimHorde.parkBh * SimHorde.BH_UNITS) < 1e-6
	ok(parked and seat2.y == SimHorde.parkBh * SimHorde.BH_UNITS, "every place, and the empty seat, parked %d up" % int(SimHorde.parkBh * SimHorde.BH_UNITS))
	ok(S.horde.mark[0] == 2 and S.horde.mark[2] == 0 and S.horde.lane.size() == 6, "marks and lanes laid")
	ok(not SimCore.ended(S), "not ended at the start")
	var pw: Array = []
	for f in S.fighters:
		pw.append(f.power)
	var h0: Array = _run(S, 900)
	var e = S.fighters[1]
	var still: bool = e.out and e.y == SimHorde.parkBh * SimHorde.BH_UNITS and e.vx == 0.0 and e.power == pw[1]
	ok(still, "the empty seat stays parked, unstepped, through 900 ticks")
	var S2 := _horde()
	var h1: Array = _run(S2, 900)
	ok(h0 == h1, "two runs give one hash (15 readings)")
	var S3 := _horde(6)
	var h2: Array = _run(S3, 120)
	ok(h2[0] != h0[0], "another seed, another hash")
	var hp0: float = e.hp
	SimDamage.hit(S, null, a, e, 50.0, {"kind": "light", "weight": "light", "region": "core"})
	ok(e.hp == hp0, "an away body takes no hit")


## Fields of a against b, walking script variables, into objects two deep; the names in skip are left out.
func _diff(a, b, path: String, skip: Array, depth: int, out: Array) -> void:
	for p in a.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or skip.has(p.name):
			continue
		var va = a.get(p.name)
		var vb = b.get(p.name)
		if typeof(va) == TYPE_OBJECT and va != null and typeof(vb) == TYPE_OBJECT and vb != null:
			if depth > 0 and va.get_script() == vb.get_script():
				_diff(va, vb, path + p.name + ".", [], depth - 1, out)
			continue
		if typeof(va) != typeof(vb) or va != vb:
			out.append("%s%s: %s vs %s" % [path, p.name, str(va).left(40), str(vb).left(40)])


## A scripted run: every place in the fight falls `after` ticks after it came in. Returns the readings.
func _scripted(S: SimState, after: int, ticks: int, ref = null, idle: bool = false) -> Dictionary:
	var r := {"maxIn": 0, "sizeKept": true, "refills": 0, "diffs": [], "awayHit": 0, "awayPower": 0, "packTier": 0, "hs": [], "endT": -1, "waves": 0}
	var since: Array = [0, 0, 0, 0, 0]
	var pw: Array = []
	for f in S.fighters:
		pw.append(f.power)
	var skip: Array = ["x", "y", "z", "vx", "vy", "face", "keys", "hd", "out", "ai", "input"]
	for t in range(ticks):
		var outs: Array = []
		for f in S.fighters:
			outs.append(f.out)
		if idle:   # (the backstop row: a pad that never presses, kept on its feet, so only the cap can end the run)
			S.fighters[0].hp = S.fighters[0].maxhp
			S.fighters[0].brink = false
		SimCore.step(S, [null if idle else _pad(t), null, null, null, null])
		for e in S.out.fx:
			if e.type == "damage" and int(e.victim) >= 0 and int(e.victim) < 5 and outs[int(e.victim)]:
				r.awayHit += 1
			if e.type == "cue" and e.kind == "horde_wave":
				r.waves += 1
		S.out.fx.clear()
		S.out.feed.clear()
		var n: int = 0
		for k in range(5):
			var f = S.fighters[k]
			if outs[k] and f.out and f.power != pw[k]:
				r.awayPower += 1
			if k >= 2 and not f.out and f.power > 0.0:
				r.packTier += 1
			pw[k] = f.power
			if k < 2:
				continue
			if not f.out:
				n += 1
				if outs[k]:   # came in this tick: compare with a new match's body of that fighter
					r.refills += 1
					if ref != null and r.diffs.size() < 12:
						SimHorde.fresh(S, k, String(SimHorde.packCfg(f.hd.kind).fighter), f.x, f.y)   # (again, in place: compared at once, before any of the sim's tick has run on it)
						var d: Array = []
						_diff(f, ref, "", skip, 2, d)
						if not d.is_empty():
							r.diffs.append("refill %d: %s" % [r.refills, ", ".join(d.slice(0, 6))])
					since[k] = 0
				else:
					since[k] += 1
					if since[k] >= after and f.hd.phase != 6:
						DirHorde.fell(S, k, 1)
		r.maxIn = maxi(r.maxIn, n)
		r.sizeKept = r.sizeKept and S.fighters.size() == _slots()
		if t % 300 == 299:
			r.hs.append(SimHash.stateHash(S).gameplay)
		if SimCore.ended(S):
			r.endT = t
			break
	return r


func _t2() -> void:
	print("-- T2: falls, refills, the waves, the end")
	var R0 := _horde()
	var ref = R0.fighters[2]   # a new match's fodder: the same fighter as every refill in the trial
	var S := _horde()
	var r: Dictionary = _scripted(S, 30, 20000, ref)
	ok(r.refills >= 200, "200 refills or more (%d)" % r.refills)
	if not r.diffs.is_empty():
		for d in r.diffs:
			print("  " + d)
	ok(r.diffs.is_empty(), "reading 3: a body made fresh equals a new match's body (position, keys, horde state aside)")
	ok(r.maxIn <= 3 and r.sizeKept, "reading 4: never more than 3 places in (%d), the list always %d" % [r.maxIn, _slots()])
	ok(r.awayHit == 0 and r.awayPower == 0, "reading 20: no hit on an away body (%d), no power gained by one (%d)" % [r.awayHit, r.awayPower])
	ok(r.packTier == 0, "reading 20: a pack body's power stays at nothing (%d ticks above)" % r.packTier)
	ok(r.waves == 8 and r.endT > 0 and S.horde.over == 1, "eight waves, then the run ends cleared (waves %d, over %d at tick %d)" % [r.waves, S.horde.over, r.endT])
	var total: int = 0   # the waves' bodies alone, from the data (621 until horde-tougher's shaped waves)
	for w in SimHorde.data().waves:
		total += int(w.fodder) + int(w.bruiser) + int(w.speedster)
	ok(total > 0 and S.horde.felled == total and S.horde.sent == total, "every body of the waves sent and felled alone (%d, %d of the data's %d)" % [S.horde.sent, S.horde.felled, total])
	ok(SimCore.ended(S), "the match has ended")
	var S1 := _horde()
	var r1: Dictionary = _scripted(S1, 30, 20000)
	var S2 := _horde()
	var r2: Dictionary = _scripted(S2, 30, 20000)
	ok(r2.hs == r1.hs and r2.endT == r1.endT and r1.hs.size() > 20, "reading 2: two scripted runs, one hash through %d refills (%d readings)" % [r1.refills, r1.hs.size()])
	# two seats in: the counts x 1.5
	var S3 := _horde(5, true)
	var r3: Dictionary = _scripted(S3, 30, 30000)
	var want: int = 0
	for row in SimHorde.data().waves:
		for kk in ["fodder", "bruiser", "speedster"]:
			want += int(floor(float(row[kk]) * float(SimHorde.data().two.countMul) + 0.5))
	ok(S3.horde.sent == want and S3.horde.over == 1, "two seats: %d bodies (each wave's count x the data's two.countMul, rounded) (%d, over %d)" % [want, S3.horde.sent, S3.horde.over])
	# the backstop: nothing falls
	var S4 := _horde()
	var r4: Dictionary = _scripted(S4, 1 << 30, DirHorde.capTicks() + 10, null, true)
	ok(S4.horde.over == 3 and r4.endT >= DirHorde.capTicks() - 30, "nothing falls: the backstop ends the run at 12:00 (over %d at tick %d)" % [S4.horde.over, r4.endT])


## The build Orb plays: the energy model, the dash, the slip and the kick on by setup, flat-out flight at 3,500 (section 8.1).
const PLAYS: Dictionary = {"power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true]}


## The nearest pack body in the fight to slot s, or null.
func _near(S: SimState, s: int):
	var a = S.fighters[s]
	var best = null
	var bd: float = INF
	for k in range(2, 5):
		var M = S.fighters[k]
		if M.out or M.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, M)
		if d < bd:
			bd = d
			best = M
	return best


## A scripted hunter: flies at the nearest pack body and taps X four times a second inside the lunge's reach; weights by `mix` ("x", "xy", "xyb").
func _hunter(S: SimState, s: int, t: int, mix: String = "x") -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[s]
	var M = _near(S, s)
	if M == null:
		return i
	var d: float = DirBands.dist(a, M)
	var dx: float = SimWrap.sdx(a.x, M.x)
	if d > DirHorde.lungeReach(S) * 0.7:
		i.mx = 1.0 if dx > 0.0 else -1.0
		i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = absf(dx) > 1500.0
	if d <= DirHorde.lungeReach(S) and t % 15 == 0:
		var n: int = (t / 15) % 6
		if mix == "xyb" and n == 5:
			i.sig = true
		elif mix != "x" and n % 3 == 2:
			i.heavy = true
		else:
			i.light = true
	return i


## A pad that presses everything in turn: X, Y, B, A, RB with X and Y, the right stick with and without RB, a hold's edge, the guard, the dodge, the charge.
func _everything(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mx = 1.0 if (t / 120) % 2 == 0 else -1.0
	match t % 26:
		0: i.light = true
		2: i.heavy = true
		4: i.sig = true
		6: i.context = true
		8:
			i.mode = 1
			i.light = true
		10:
			i.mode = 1
			i.heavy = true
		12:
			i.rsStart = true
			i.rsHeld = true
			i.rsDir = 1
		13:
			i.rsRelease = true
			i.rsDir = 1
		15:
			i.rsStart = true
			i.rsHeld = true
			i.rsMask = 2
			i.rsDir = 1
		16:
			i.rsHeld = true
			i.rsMask = 2
			i.rsDir = 1
		17:
			i.rsRelease = true
			i.rsMask = 2
			i.rsDir = 1
		19:
			i.lightHeld = true
			i.upgrade = 1
		21:
			i.guard = true
			i.guardPress = true
		23: i.dodge = true
		25: i.charge = true
	return i


## Readings 14 and 19 over a run: hits on one's own side, exchanges, locked seats, late refusals; and the blows' cues.
func _watch(S: SimState, ticks: int, pad: Callable, two: bool = false) -> Dictionary:
	var r := {"own": 0, "packPack": 0, "ex": 0, "locked": 0, "late": 0, "start": 0, "whiff": 0, "air": 0, "felled0": S.horde.felled, "wave1T": -1, "refused": {}, "seatHits": 0, "self": 0}
	for t in range(ticks):
		var ins: Array = [pad.call(S, 0, t), pad.call(S, 1, t) if two else null, null, null, null]
		SimCore.step(S, ins)
		for e in S.out.fx:
			if e.type == "damage" and int(e.attacker) >= 0 and int(e.victim) >= 0:
				var sa: int = SimHorde.side(S, int(e.attacker))
				var sv: int = SimHorde.side(S, int(e.victim))
				if int(e.attacker) == int(e.victim):
					r.self += 1   # (a fighter's own blast coming back on him, as one-on-one: not a hit on his side)
				elif sa == 0 and sv == 0:
					r.own += 1
					if r.own <= 4:
						print("  own-side hit: tick %d, %d on %d, kind %s, amount %.1f" % [t, int(e.attacker), int(e.victim), String(e.kind), float(e.amount)])
				elif sa == 1 and sv == 1:
					r.packPack += 1
				if sa == 0 and sv == 1:
					r.seatHits += 1
			elif e.type == "cue":
				if e.kind == "horde_blow":
					if e.text == "start":
						r.start += 1
					elif e.text == "whiff":
						r.whiff += 1
					elif e.text == "air":
						r.air += 1
				elif e.kind == "stick_refused" and e.source == "late":
					r.late += 1
				elif e.kind == "press_refused" or e.kind == "stick_refused":
					r.refused[e.source] = int(r.refused.get(e.source, 0)) + 1   # (the stick's refusals are said as stick_refused, the buttons' as press_refused)
				elif e.kind == "horde_rest" and r.wave1T < 0:
					r.wave1T = t
		S.out.fx.clear()
		S.out.feed.clear()
		if S.dirS.ex != null:
			r.ex += 1
		for s in range(2):
			if S.fighters[s].state == "locked":
				r.locked += 1
		if r.wave1T >= 0 and ticks > 100000:
			break
	return r


func _t3() -> void:
	print("-- T3: the mark, the player's pack blows, no exchange, the side rule")
	var S := _horde(5, false, PLAYS)
	ok(S.powerOn and S.dashOn and S.kickOn and SimDirStick_on(), "the build Orb plays: the model, the dash, the kick, the right stick on")
	var r: Dictionary = _watch(S, 12000, func(S_, s, t): return _hunter(S_, s, t, "x"))
	print("  X only: blows %d, whiffs %d, at the air %d, felled %d, wave 1 cleared at tick %d" % [r.start, r.whiff, r.air, S.horde.felled, r.wave1T])
	ok(r.wave1T > 0, "a scripted pad clears wave 1 with X (cleared at tick %d)" % r.wave1T)
	ok(r.own == 0 and r.packPack == 0, "reading 14: no hit on one's own side (seat on seat %d, pack on pack %d)" % [r.own, r.packPack])
	ok(r.ex == 0 and r.locked == 0, "reading 19: no exchange (%d ticks), no seat locked (%d ticks)" % [r.ex, r.locked])
	var S2 := _horde(7, false, PLAYS)
	var r2: Dictionary = _watch(S2, 12000, func(S_, s, t): return _hunter(S_, s, t, "xyb"))
	print("  X, Y and B: blows %d, whiffs %d, felled %d, wave %d" % [r2.start, r2.whiff, S2.horde.felled, S2.horde.wave])
	ok(r2.wave1T > 0, "a pad with all three weights clears wave 1 (tick %d)" % r2.wave1T)
	var S3 := _horde(9, true, PLAYS)
	var r3: Dictionary = _watch(S3, 9000, func(S_, s, t): return _everything(t + s * 7), true)
	print("  every button, two pads: refusals %s; blows %d, at the air %d" % [str(r3.refused), r3.start, r3.air])
	ok(r3.ex == 0 and r3.locked == 0 and r3.late == 0, "reading 19, every button and two pads: no exchange (%d), no seat locked (%d), no late refusal (%d)" % [r3.ex, r3.locked, r3.late])
	ok(int(r3.refused.get("horde_sig", 0)) > 0 and int(r3.refused.get("horde_grab", 0)) > 0, "the beam and the grab are refused, said (horde_sig %d, horde_grab %d)" % [int(r3.refused.get("horde_sig", 0)), int(r3.refused.get("horde_grab", 0))])
	ok(r3.own == 0 and r3.packPack == 0, "reading 14 with two pads: no hit on one's own side (seat on seat %d, pack on pack %d; a fighter's own blast on himself %d, as one-on-one)" % [r3.own, r3.packPack, r3.self])


func SimDirStick_on() -> bool:
	return DirStick.on()


## Steps a recorded match: seat 0's hunter, seat 1's pad (a hunter too, once it is in), the pack its own.
func _recStep(rec: SimReplay, t: int) -> void:
	var S: SimState = rec.S
	rec.step([_hunter(S, 0, t, "x"), _hunter(S, 1, t + 7, "x") if S.fighters[1].ai == null else null, null, null, null])
	S.out.fx.clear()
	S.out.feed.clear()


func _t5() -> void:
	print("-- T5: going down and getting up; the second seat joining, leaving and coming back")
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S := SimCore.createSim()
	var rec: SimReplay = SimReplay.recorder(S, 13, {"p1": false, "p2": true}, su)
	var a = S.fighters[0]
	var b = S.fighters[1]
	for t in range(600):
		_recStep(rec, t)
	ok(b.out and b.hd.was == 0, "seat 1 empty: away")
	rec.toggle(1)   # a pad joins
	var t0: int = 600
	_recStep(rec, t0)
	ok(not b.out and b.ai == null and b.hd.phase == 2 and b.hd.was == 1 and S.fighters.size() == _slots(), "reading 15: the second pad's fighter is in the list on the tick after the join")
	var x0: float = b.x
	for t in [t0 + 1, t0 + 2]:
		var held := SimIntent.new()
		held.mx = 1.0   # the joining pad holds its stick (the hunter pad holds none with a body near, so the row read where the pack was)
		rec.step([_hunter(S, 0, t, "x"), held, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	ok(b.x != x0 or absf(b.vx) > 0.0, "... and reading its pad (it moves under its own stick)")
	for t in range(t0 + 3, t0 + 600):
		_recStep(rec, t)
	var hp1: float = b.hp
	var ph1: int = b.hd.phase
	rec.toggle(1)   # it leaves
	_recStep(rec, t0 + 600)
	ok(b.out and b.y == SimHorde.parkBh * SimHorde.BH_UNITS and b.hp == hp1, "a leave: away and parked, its body kept, no error")
	for t in range(t0 + 601, t0 + 900):
		_recStep(rec, t)
	rec.toggle(1)   # it comes back
	_recStep(rec, t0 + 900)
	ok(not b.out and b.hp <= hp1 and b.hd.phase == ph1, "reading 15: coming back never raises the body (%.0f, was %.0f) and keeps its phase" % [b.hp, hp1])
	var rp: Dictionary = rec.finish().duplicate(true)   # (the replay ends here: the rows below set state by hand)
	# seat 0 goes down at its last legs; seat 1 plays on; a downed seat takes no hit and reads no input
	a.hp = 0.0
	var downAt: int = -1
	var hitDown: int = 0
	for t in range(t0 + 901, t0 + 4000):
		var inDown: bool = a.hd.phase == 7
		var hpd: float = a.hp
		rec.step([SimIntent.new() if a.ai == null else null, _hunter(S, 1, t + 7, "x") if S.fighters[1].ai == null else null, null, null, null])   # seat 0 stands (its last legs): the pack's blow that downs it comes
		S.out.fx.clear()
		S.out.feed.clear()
		if inDown and a.hp < hpd:
			hitDown += 1
		if downAt < 0 and a.hd.phase == 7:
			downAt = t
		if downAt >= 0 and t == downAt + 20:
			rec.toggle(0)   # the downed player leaves ...
		if downAt >= 0 and t == downAt + 40:
			rec.toggle(0)   # ... and comes back: still down (soon after, so no wave end comes between: a wave end lifts a downed seat by itself, down.backAtWaveEnd)
			_recStep(rec, t + 1)
			ok(a.hd.phase == 7 and S.horde.rest == 0, "reading 15: leaving and coming back never lifts a downed seat (no wave end between: rest %d)" % S.horde.rest)
			break
	ok(downAt > 0 and S.horde.over == 0, "seat 0 down at its last legs (tick %d); the run goes on with seat 1 up" % downAt)
	ok(hitDown == 0, "reading 20: no hit lands on a downed player (%d)" % hitDown)
	var upAt: int = -1
	var w0: int = S.horde.wave
	for t in range(t0 + 4100, t0 + 30000):
		_recStep(rec, t)
		if a.hd.phase != 7 and upAt < 0:
			upAt = t
			break
	ok(upAt > 0 and a.hp > 0.0 and a.hp <= float(SimHorde.data().down.backBody) + 1e-6, "the downed player gets up when the wave is cleared, with %.0f of the body (%.0f at tick %d)" % [float(SimHorde.data().down.backBody), a.hp, upAt])
	var res: Dictionary = SimReplay.play(rp)
	ok(bool(res.ok), "reading 15: a replay with both seats, a join, a leave and a return reproduces (%s, first bad tick %d, %d toggles)" % [String(res.reason), int(res.firstBadTick), rp.toggles.size()])
	# alone, going down ends the run
	var S2 := _horde(15, false, PLAYS)
	S2.fighters[0].hp = 0.0
	for t in range(4000):
		SimCore.step(S2, [null, null, null, null, null])
		S2.out.fx.clear()
		S2.out.feed.clear()
		if SimCore.ended(S2):
			break
	ok(S2.horde.over == 2 and SimCore.ended(S2), "alone, going down ends the run (over %d)" % S2.horde.over)
	for stays in [0, 1]:
		_t5leave(stays)


## One player is down when the other's seat empties. Both ways of leaving reach the sim as SimCore.toggleAI before a tick: a pad taken out on one PC (the
## host's toggle_ai), and a PC that drops out of an online match (NetSession._switch). Who stays may be either seat: online, each PC keeps its own.
func _t5leave(stays: int) -> void:
	var who: String = "seat %d stays, seat %d leaves" % [stays, 1 - stays]
	for way in ["up", "down", "back"]:
		var S := _horde(17, true, PLAYS)
		var P = S.fighters[stays]
		var Q = S.fighters[1 - stays]
		_t7step(S, 30)
		if way != "up":
			DirHorde._down(S, P)
		_t7step(S, 5)
		ok(S.horde.over == 0 and P.hd.phase == (2 if way == "up" else 7), "%s: before it leaves the run is on (%s)" % [who, "both up" if way == "up" else "the one who stays is down"])
		if way == "back":
			SimCore.toggleAI(S, stays)   # the downed one leaves first: who's left is up, and plays on
			_t7step(S, 5)
			ok(P.out and S.horde.over == 0, "%s: the downed one gone too, the other plays on" % who)
			SimCore.toggleAI(S, 1 - stays)
			_t7step(S, 5)
			SimCore.toggleAI(S, stays)   # ... then the other leaves, and the downed one comes back to a run with nobody up
		else:
			SimCore.toggleAI(S, 1 - stays)
		S.out.fx.clear()
		SimCore.step(S, [SimIntent.new() if S.fighters[0].ai == null else null, SimIntent.new() if S.fighters[1].ai == null else null, null, null, null])
		var said: Array = S.out.fx.filter(func(e): return e.type == "cue" and String(e.kind) == "horde_over").map(func(e): return String(e.text))
		if way == "up":
			ok(Q.out and S.horde.over == 0 and said.is_empty(), "%s: the one who stays is up, and the run goes on" % who)
		else:
			ok(Q.out and S.horde.over == 2 and SimCore.ended(S) and said == ["down"], "%s, %s: the run ends on that tick as down, said once (over %d, %s)" % [who, "the one who stays is down" if way == "down" else "the downed one comes back alone", S.horde.over, str(said)])
		SimCore.dispose(S)


## T6, a heavy's fall (Game Design's page section 1: "a heavy launches it for real, through buildings, by the launch that exists"; Encounter's
## review of the draft, 2026-12-06). Over a town, forty places a step apart: the launch planner plans it, never the knock-back, and a building
## in the blow's cone is offered (BUILDING SMASH). A body sent at one goes through it: the building is struck, the body goes away once it has
## landed, and nobody dies. The fall draws nothing from the match's stream (G5: its draws are keyed on the run's falls).
func _t6() -> void:
	var S: SimState = _horde(5)
	var A = S.fighters[0]
	var M = _inFight(S, 600)
	ok(M != null, "T6: a pack body in the fight")
	if M == null:
		SimCore.dispose(S)
		return
	var town: float = _town(S)
	var tried: int = 0
	var planned: int = 0
	var offered: int = 0
	var chosen: int = 0
	var knock: int = 0
	var drew: int = 0
	var went: int = 0
	var struck: int = 0
	var away: int = 0
	var names: Dictionary = {}
	var cas0: float = S.world.casualties
	for k in range(40):
		if M == null:
			break
		var x: float = SimWrap.wrap(town + float(k - 20) * 41.0 * SimConst.WS)
		_ready(S, A, M, x)
		S.out.fx.clear()
		S.horde.up = 99   # (the check's: no fall here clears a wave)
		var a0: int = S.rng.a
		DirHorde._fell(S, A, M, 3)
		if S.rng.a != a0:
			drew += 1
		tried += 1
		var e = null
		for ev in S.out.fx:
			if ev.type == "launch_plan":
				e = ev
		if e == null:
			continue
		planned += 1
		var best: String = String(e.chosen)
		names[best] = int(names.get(best, 0)) + 1
		if String(e.text).contains("BUILDING SMASH"):
			offered += 1
		if best == "KNOCK BACK":
			knock += 1
		if best != "BUILDING SMASH":
			continue
		chosen += 1
		if went >= 3:
			continue
		var bi: int = int(String(e.text).split("|")[0].split(" ")[1].split("#")[1])   # the best first: "BUILDING SMASH#bi score"
		var b = S.buildings[bi]
		var hp0: float = b.hp
		went += 1
		for _t in range(900):
			A.hp = A.maxhp   # (the check's: the seat stays up while the flight is followed)
			SimCore.step(S, [SimIntent.new(), null, null, null, null])
			S.out.fx.clear()
			S.out.feed.clear()
			if M.out:
				break
		if b.hp < hp0 or not b.alive:
			struck += 1
		if M.out:
			away += 1
		M = _inFight(S, 900)
	print("      T6: %d falls over the town, chosen: %s" % [tried, str(names)])
	ok(tried == 40 and planned == tried and knock == 0, "T6: a heavy's fall is planned by the launch planner, never the knock-back (%d of %d planned, %d knock-backs)" % [planned, tried, knock])
	ok(offered > 0 and chosen > 0, "T6: a building in the blow's cone is offered (%d of %d places over the town) and taken (%d)" % [offered, tried, chosen])
	ok(went > 0 and struck == went and away == went, "T6: sent at a building, the body goes through it (%d of %d struck) and goes away once it has landed (%d)" % [struck, went, away])
	ok(S.world.casualties == cas0 and cas0 == 0.0, "T6: nobody dies (bystander deaths %.0f)" % S.world.casualties)
	ok(drew == 0, "T6: a heavy's fall draws nothing from the match's stream (%d of %d drew)" % [drew, tried])
	SimCore.dispose(S)
	if DirSwing.tipOn():
		_t6tips()


## T6 with the tips on (Game Design, rulings-2026-12-15.md section 2.1's note): a send at a building that stands tip.minDeg or more off the course tips the course toward it once the body has landed, never before the strike.
## Every fall begins from the same quiet moment (a snapshot), so no earlier fall's tip is still turning or resting (tip.minSec). A send at a building on course already isn't meant to tip and isn't counted. Each send says what became of its tip.
func _t6tips() -> void:
	var S: SimState = _horde(5)
	var M = _inFight(S, 600)
	for _t in range(600):
		if not S.swing.active:
			break
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
	M = _inFight(S, 600)
	if M == null or S.swing.active:
		ok(false, "T6 with the tips on: saw nothing: no quiet moment with a pack body in the fight")
		SimCore.dispose(S)
		return
	var k: int = S.fighters.find(M)
	var snap = NetSnapshot.take(S)
	var town: float = _town(S)
	var least: float = float(SimHorde.data().tip.minDeg)
	var falls: int = 0
	var onCourse: int = 0
	var meant: int = 0
	var turned: int = 0
	var early: int = 0
	for at in range(320):
		if meant >= 5:
			break
		NetSnapshot.restore(S, snap)
		var A = S.fighters[0]
		M = S.fighters[k]
		var face: float = 1.0 if at % 2 == 0 else -1.0
		var x: float = SimWrap.wrap(town + float((at / 4) - 40) * 41.0 * SimConst.WS)
		_ready(S, A, M, x)
		A.x = SimWrap.wrap(x - 60.0 * face)
		A.face = face
		if at % 4 >= 2:
			M.y += 160.0
			A.y = M.y
		S.horde.up = 99   # (the check's: no fall here clears a wave)
		S.horde.felled = at   # (the planner's draw is keyed on the run's falls)
		S.out.fx.clear()
		S.out.feed.clear()
		DirHorde._fell(S, A, M, 3)
		falls += 1
		var bi: int = -1
		for ev in S.out.fx:
			if ev.type == "launch_plan" and String(ev.chosen) == "BUILDING SMASH":
				bi = int(String(ev.text).split("|")[0].split(" ")[1].split("#")[1])
		if bi < 0:
			continue
		var off: float = absf(DirSwing._buildingTurn(S, A, bi))
		if off < least:
			onCourse += 1
			continue
		meant += 1
		var b = S.buildings[bi]
		var hp0: float = b.hp
		var said: Array = []
		var tip: int = -1
		var struck: int = -1
		var landed: int = -1
		for t in range(960):
			for l in S.out.feed:
				if String(l.tag) == "SWING tip":
					said.append(String(l.sub))
			S.out.fx.clear()
			S.out.feed.clear()
			if tip >= 0 or (landed >= 0 and t > landed + 60):
				break
			A.hp = A.maxhp
			SimCore.step(S, [SimIntent.new(), null, null, null, null])
			for ev in S.out.fx:
				if tip < 0 and ev.type == "cue" and String(ev.kind) == "swing_place" and String(ev.source) == "tip" and String(ev.text) == "building":
					tip = t
			if struck < 0 and (b.hp < hp0 or not b.alive):
				struck = t
			if landed < 0 and M.out:
				landed = t
				if tip < 0:
					said.append("(landed: rest rule '%s', turning %s, a tip waiting %s)" % [DirSwing.restRule(S), str(S.swing.active), str(DirHorde.tipWaiting(S))])
		turned += 1 if tip >= 0 else 0
		early += 1 if tip >= 0 and (struck < 0 or tip < struck) else 0
		print("  T6 read: fall %d, building %d, %.1f degrees off: struck on tick %d, landed %d, tipped %d; said: %s" % [at, bi, off, struck, landed, tip, "; ".join(said)])
	SimCore.dispose(S)
	ok(meant >= 3 and turned == meant and early == 0, "T6 with the tips on (section 2.1's note): %sthe course tipped toward the building after %d of %d sends meant to (3 at least; %s degrees off or more), at the landing, never before the strike (%d early); %d more sends at a building on course already, %d falls in all" % ["saw nothing, or too little: " if meant < 3 else "", turned, meant, str(least), early, onCourse, falls])


## The first pack body in the fight, stepping an idle pad up to `ticks` ticks for one; null if none comes.
func _inFight(S: SimState, ticks: int):
	for _t in range(ticks):
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			if not f.out and f.hd.phase >= 2 and f.hd.phase <= 5:
				return f
		S.fighters[0].hp = S.fighters[0].maxhp
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	return null


## The middle of the densest town (launch_cuts_check's way): the building with the most others within 900 world units.
func _town(S: SimState) -> float:
	var xs: Array = []
	for b in S.buildings:
		if b.alive:
			xs.append(float(b.x))
	var best: int = -1
	var bx: float = 0.0
	for i in range(xs.size()):
		var n: int = 0
		for x2 in xs:
			if absf(SimWrap.sdx(float(xs[i]), float(x2))) < 900.0 * SimConst.WS:
				n += 1
		if n > best:
			best = n
			bx = float(xs[i])
	return bx


## The seat a step behind the pack body at x, in the air over the ground, facing it; both free and still, the body in the fight.
func _ready(S: SimState, A, M, x: float) -> void:
	M.x = x
	M.y = WorldTerrain.groundY(S, x) + 160.0
	A.x = SimWrap.wrap(x - 60.0)
	A.y = M.y
	A.face = 1.0
	for f in [A, M]:
		f.vx = 0.0
		f.vy = 0.0
		f.state = "free"
		f.rush = null
		f.stunTicks = 0
		f.hd.at = 0
		f.hd.t = 0
	M.hd.phase = 2


## T7 (Camera's find, 2026-12-06): no rush homes on a body that has gone. A seat's lunge in flight when the partner fells its mark, (a) dropped
## where it stands and parked, (c) sent by a heavy: the lunge's flight ends that tick and the seat never goes after the body (the blow whiffs at its
## tick). (b) A place's entrance at a seat that leaves: the entrance ends, and the place never rises toward the parked seat.
func _t7() -> void:
	print("-- T7: no rush homes on a body that has gone")
	for w in [1, 3]:
		_t7lunge(w)
	_t7leave()
	_t7windup()


func _t7match() -> SimState:
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": false}, su)
	return S


## Both seats played, both kept up; `ticks` steps with idle pads.
func _t7step(S: SimState, ticks: int) -> void:
	for _t in range(ticks):
		for s in range(SimHorde.seats):
			S.fighters[s].hp = S.fighters[s].maxhp
		SimCore.step(S, [SimIntent.new(), null if S.fighters[1].ai != null else SimIntent.new(), null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()


## (a) w 1, (c) w 3: seat 0 lunges at a body; seat 1 fells it with a blow of weight w while the lunge flies.
func _t7lunge(w: int) -> void:
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var B = S.fighters[1]
	var M = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if M == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				M = S.fighters[k]
		if M != null:
			break
		_t7step(S, 1)
	var tag: String = "T7%s (%s)" % ["a" if w == 1 else "c", "the mark dropped" if w == 1 else "the mark sent by a heavy"]
	ok(M != null, "%s: a pack body in the fight" % tag)
	if M == null:
		SimCore.dispose(S)
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].hd.phase == 3:
			DirHorde._spoil(S, S.fighters[k])
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000   # (the check's: no pack blow comes due on the seats while the lunge is read, so none spoils it)
	A.x = SimWrap.wrap(M.x - 6.0 * DirBands.BH)   # inside the lunge's reach, past the step-in: the lunge flies
	A.y = M.y
	A.face = 1.0
	A.vx = 0.0
	A.vy = 0.0
	A.state = "free"
	A.rush = null
	A.hd.at = 0
	A.hd.buf = 0
	DirHorde._throw(S, A, 1)
	M = DirBrawl.rivalOf(S, A)   # the body the lunge picked (the nearest in reach)
	var flying: bool = false
	for _t in range(40):
		_t7step(S, 1)
		if A.rush != null and A.rush.tgt == M:
			flying = true
			break
	var y0: float = A.y
	var x0: float = A.x
	var far: float = 0.0
	var on: int = 0
	if flying:
		S.horde.up = 99   # (the check's: this fall clears no wave)
		B.x = SimWrap.wrap(M.x - DirBands.BH)
		B.y = M.y
		B.face = 1.0
		DirHorde._fell(S, B, M, w)   # the partner's blow: a light drops it (away, parked); a heavy sends it (launched, not yet away)
		on = 1 if A.rush != null else 0
		for _t in range(30):
			_t7step(S, 1)
			far = maxf(far, maxf(A.y - y0, absf(SimWrap.sdx(x0, A.x))))
	ok(flying, "%s: a lunge in flight at the body when it falls" % tag)
	ok(flying and on == 0 and A.rush == null, "%s: the lunge's flight ends on the fall's tick" % tag)
	ok(flying and far < DirBands.BH, "%s: the seat never goes after the body (%.0f u at most from where it was, against %.0f)" % [tag, far, DirBands.BH])
	SimCore.dispose(S)


## (d) seat 0's lunge still winding up when seat 1 fells its body (the gate pad's run 6, ticks 1142-1150): the lunge never flies, after the body or
## after the one its mark moves to, and its blow is spent at its tick.
func _t7windup() -> void:
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var B = S.fighters[1]
	var M = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if M == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				M = S.fighters[k]
		if M != null:
			break
		_t7step(S, 1)
	ok(M != null, "T7d: a pack body in the fight")
	if M == null:
		SimCore.dispose(S)
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].hd.phase == 3:
			DirHorde._spoil(S, S.fighters[k])
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000   # (the check's: no pack blow comes due on the seats, so none spoils the lunge)
	A.x = SimWrap.wrap(M.x - 6.0 * DirBands.BH)   # inside the lunge's reach, past the step-in: a wind-up, then the flight
	A.y = M.y
	A.face = 1.0
	A.vx = 0.0
	A.vy = 0.0
	A.state = "free"
	A.rush = null
	A.hd.at = 0
	A.hd.buf = 0
	DirHorde._throw(S, A, 1)
	M = DirBrawl.rivalOf(S, A)
	var winding: bool = A.hd.at != 0 and A.hd.t > S.tick and A.rush == null
	var x0: float = A.x
	var y0: float = A.y
	var far: float = 0.0
	var due: int = A.hd.at
	if winding:
		S.horde.up = 99   # (the check's: this fall clears no wave)
		B.x = SimWrap.wrap(M.x + DirBands.BH)
		B.y = M.y
		B.face = -1.0
		DirHorde._fell(S, B, M, 1)   # the partner's light drops it during seat 0's wind-up
		for _t in range(maxi(1, due - S.tick) + 5):
			_t7step(S, 1)
			far = maxf(far, maxf(absf(A.y - y0), absf(SimWrap.sdx(x0, A.x))))
	ok(winding, "T7d: a lunge winding up at the body when the partner fells it")
	ok(winding and far < DirBands.BH, "T7d: the lunge never flies, after it or after another body (%.0f u at most from where it was, against %.0f)" % [far, DirBands.BH])
	ok(winding and A.hd.at == 0, "T7d: its blow is spent at its tick")
	SimCore.dispose(S)


## (b) seat 1 leaves with a place arriving at it.
func _t7leave() -> void:
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var B = S.fighters[1]
	for k in range(SimHorde.seats, S.fighters.size()):
		S.horde.mark[k] = 0   # (the check's: whichever place refills next arrives at seat 1, the one with no body on it)
	var E = null
	var waited: int = 0
	var fell: int = 0
	while waited < 3000:
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			if not f.out and f.hd.phase == 1 and f.rush != null and f.rush.tgt == B:
				E = f
		if E != null:
			break
		var on0: int = 0
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			on0 += 1 if not S.fighters[k].out and S.horde.mark[k] == 0 else 0
		for k in range(SimHorde.seats, S.fighters.size()):
			if S.horde.mark[k] == 0 and on0 < 2:
				continue   # one stays on seat 0: a place arrives at the seat with fewer on it, so the next comes to seat 1 (with none on either it goes to seat 0, again and again)
			if not S.fighters[k].out and S.fighters[k].hd.phase >= 2 and S.fighters[k].hd.phase <= 5:
				fell += 1
				S.horde.up = 99
				DirHorde.fell(S, k)   # (the check's: bodies fall so places refill, until one arrives at seat 1)
				break
		_t7step(S, 1)
		waited += 1
	ok(E != null, "T7b: a place arriving at seat 1 (after %d ticks and %d falls; seat 1 %s, the wave has %d left to send)" % [waited, fell, "away" if B.out else "in, phase %d" % B.hd.phase, DirHorde._left(S.horde)])
	if E != null:
		var ey: float = E.y
		var etop: float = E.y
		SimCore.toggleAI(S, 1)   # seat 1 leaves
		for _t in range(30):
			_t7step(S, 1)
			etop = maxf(etop, E.y)
		ok(B.out and (E.rush == null or E.rush.tgt != B),"T7b: seat 1 away, and no rush of the arriving place homes on it")
		ok(etop - maxf(ey, A.y) < 4.0 * DirBands.BH, "T7b: the place never rises toward the parked seat (%.0f u above its start or seat 0 at most)" % (etop - maxf(ey, A.y)))
	SimCore.dispose(S)


## T8 (Simulation's G3, 2026-12-06): a lunge is paced by distance at the lunge's speed. (a) Its body streaks off during the wind-up, faster than
## the lunge, over open ground, so that the wind-up ends with it at 0.96 of the lunge's reach and the next tick past it (from the reach, which the
## match's flat-out flight sets; it was 3,000 units in 16 ticks along the ground, which a start by high ground lifted past the reach before the
## flight): no step of the flight is longer than the lunge's, the flight stops once the body is beyond the lunge's reach, and the blow is spent at
## once as a whiff. (b) A lunge at a still body lands, a hit, on the tick it was due.
func _t8() -> void:
	print("-- T8: a lunge is paced by distance")
	for streak in [true, false]:
		_t8one(streak)


func _t8one(streak: bool) -> void:
	var tag: String = "T8a (its body streaks off)" if streak else "T8b (a still body)"
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var M = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if M == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				M = S.fighters[k]
		if M != null:
			break
		_t7step(S, 1)
	ok(M != null, "%s: a pack body in the fight" % tag)
	if M == null:
		SimCore.dispose(S)
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].hd.phase == 3:
			DirHorde._spoil(S, S.fighters[k])
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000   # (the check's: no pack blow comes due on the seats, so none spoils the lunge)
	M.hd.phase = 5   # still while the seat presses (reeling, no input)
	M.hd.t = S.tick + 100000
	M.vx = 0.0
	M.vy = 0.0
	M.rush = null
	if streak:   # level, with no ground in the streak's way
		var top: float = -INF
		for j in range(-2, 41):
			top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(M.x + float(j) * 100.0)))
		M.y = top + 4.0 * DirBands.BH
	A.x = SimWrap.wrap(M.x - 2.0 * DirBands.BH)   # past the step-in, inside the lunge's reach: a wind-up, then the flight
	A.y = M.y
	A.face = 1.0
	A.vx = 0.0
	A.vy = 0.0
	A.state = "free"
	A.rush = null
	A.hd.at = 0
	A.hd.buf = 0
	DirHorde._throw(S, A, 1)
	M = DirBrawl.rivalOf(S, A)
	var mi: int = S.fighters.find(M)
	var due: int = A.hd.at
	if streak:
		M.hd.phase = 1   # an arrival's streak, away from the seat: 15 even steps, the wind-up's last one to 0.96 of the reach
		var away: float = (0.96 * DirHorde.lungeReach(S) - (2.0 * DirBands.BH - DirHorde._offset())) / float(A.hd.t - S.tick)
		var r := SimState.Rush.new()
		r.px = SimWrap.wrap(M.x + 15.0 * away)
		r.py = M.y
		r.pz = M.z
		r.end = S.T + 16.0 * SimConst.DT
		M.rush = r
	var lunge: float = DirHorde._lungeSpeed(S) * SimConst.DT
	var most: float = 0.0
	var flew: bool = false
	var stopped: bool = false
	var whiff: int = 0
	var hit: bool = false
	var spentAt: int = -1
	for _t in range(60):
		A.hp = A.maxhp
		var x0: float = A.x
		var y0: float = A.y
		var was: bool = A.rush != null
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "whiff" and int(e.actor) == 0:
				whiff += 1
			if e.type == "damage" and int(e.victim) == mi and int(e.attacker) == 0:
				hit = true
		S.out.fx.clear()
		S.out.feed.clear()
		if was or A.rush != null:
			most = maxf(most, SimDetMath.hypot(SimWrap.sdx(x0, A.x), A.y - y0))
		if A.rush != null and A.rush.tgt == M:
			flew = true
		if flew and A.rush == null and spentAt < 0 and A.hd.at == 0:
			spentAt = S.tick
			stopped = not hit
		if spentAt >= 0:
			break
	ok(flew and most <= lunge + 0.5, "%s: no step of the flight is longer than the lunge's (%.1f, against %.1f)" % [tag, most, lunge])
	if streak:
		ok(stopped and whiff == 1 and spentAt >= 0 and spentAt < due, "%s: the flight stops once the body is beyond the lunge's reach, and the blow is spent at once as a whiff, before its own tick (whiffs %d, spent at tick %d, due %d)" % [tag, whiff, spentAt, due])
	else:
		ok(hit and spentAt == due, "%s: the lunge lands, a hit, on the tick it was due (%s, tick %d, due %d)" % [tag, "hit" if hit else "no hit", spentAt, due])
	SimCore.dispose(S)


## T9 (Animation's stills, 2026-12-06): X pressed (the pad's press, through DirHorde.takes) at a still body from 58 to 250 units, the distances the
## stills measured. The seat moves on every tick from its flight's first to the blow's, in even steps, none longer than the lunge's; inside the
## step-in (1.5 x the contact offset) from the tick after the press; and the blow lands, a hit, at contact (the offset, 58).
func _t9() -> void:
	print("-- T9: X's step-in and lunge, evenly to contact")
	for d in [58.0, 70.0, 87.0, 90.0, 120.0, 160.0, 250.0]:
		_t9one(d)


func _t9one(d0: float, late: float = 0.0) -> void:
	var tag: String = ("T11 X from %.0f, the clock %.1f s on" % [d0, late]) if late > 0.0 else ("T9 X from %.0f" % d0)
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var M = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if M == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				M = S.fighters[k]
		if M != null:
			break
		_t7step(S, 1)
	ok(M != null, "%s: a pack body in the fight" % tag)
	if M == null:
		SimCore.dispose(S)
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k] != M and not S.fighters[k].out:
			DirHorde._away(S, k, "check")   # (the check's: the one body in reach)
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000   # (the check's: no pack blow comes due on the seats)
	M.hd.phase = 5   # still: reeling, no input
	M.hd.t = S.tick + 100000
	M.vx = 0.0
	M.vy = 0.0
	M.rush = null
	M.y = maxf(M.y, WorldTerrain.groundY(S, M.x) + 200.0)
	A.x = SimWrap.wrap(M.x - d0)
	A.y = M.y
	A.face = 1.0
	A.vx = 0.0
	A.vy = 0.0
	A.state = "free"
	A.rush = null
	A.hd.at = 0
	A.hd.buf = 0
	A.hd.t = 0
	var mi: int = S.fighters.find(M)
	if late > 0.0:
		S.T += late   # (the check's: a late run's clock, and its rounding)
	var steps: Array = []
	var blowAt: int = -1
	var gap: float = -1.0
	for t in range(40):
		A.hp = A.maxhp
		S.fighters[1].hp = S.fighters[1].maxhp
		var x0: float = A.x
		var y0: float = A.y
		var i := SimIntent.new()
		i.light = t == 0   # X, once, on the first tick
		SimCore.step(S, [i, SimIntent.new(), null, null, null])
		steps.append(SimDetMath.hypot(SimWrap.sdx(x0, A.x), A.y - y0))
		for e in S.out.fx:
			if e.type == "damage" and int(e.victim) == mi and int(e.attacker) == 0 and blowAt < 0:
				blowAt = t
				gap = SimDetMath.hypot(SimWrap.sdx(A.x, float(e.x)), (float(e.y) - 90.0) - A.y)
		S.out.fx.clear()
		S.out.feed.clear()
		if blowAt >= 0:
			break
	var first: int = -1
	for t in range(steps.size()):
		if steps[t] > 0.01:
			first = t
			break
	var lunge: float = DirHorde._lungeSpeed(S) * SimConst.DT
	var most: float = 0.0
	var least: float = INF
	var every: bool = first >= 0 and blowAt >= first
	if every:
		for t in range(first, blowAt + 1):
			most = maxf(most, float(steps[t]))
			least = minf(least, float(steps[t]))
			if float(steps[t]) <= 0.01:
				every = false
	var path: float = d0 - DirHorde._offset()
	ok(blowAt >= 0 and gap >= 0.0 and gap <= DirHorde._offset() + 1.0, "%s: lands, a hit, at contact (%.1f, against %.0f; on tick %d after the press)" % [tag, gap, DirHorde._offset(), blowAt])
	if path > 1.0:
		ok(every and most - least <= 1.0 and most <= lunge + 0.5, "%s: moves on every tick from its flight's first (%d) to the blow's (%d), evenly (%.1f to %.1f), none longer than the lunge's (%.1f)" % [tag, first, blowAt, least, most, lunge])
		if d0 <= DirHorde._offset() * 1.5:
			ok(first == 1, "%s: inside the step-in, it moves from the tick after the press, once that tick's dodge, guard and pack blow are read (first move on tick %d)" % [tag, first])
	SimCore.dispose(S)


## T10 (Controls' note, 2026-12-06): the stick's beam in a horde match is refused with one cue on its tick: stick_refused horde_sig, as every
## stick refusal is said, and no press_refused beside it.
func _t10() -> void:
	print("-- T10: the stick's beam is refused once")
	var S: SimState = _t7match()
	_t7step(S, 120)
	var i := SimIntent.new()
	i.rsStart = true
	i.rsHeld = true
	i.rsMask = 2   # RB: the stick's beam
	i.rsDir = 1
	S.fighters[0].hp = S.fighters[0].maxhp
	SimCore.step(S, [i, SimIntent.new(), null, null, null])
	var stickN: int = 0
	var pressN: int = 0
	for e in S.out.fx:
		if e.type == "cue" and int(e.actor) == 0 and String(e.source) == "horde_sig":
			if String(e.kind) == "stick_refused":
				stickN += 1
			elif String(e.kind) == "press_refused":
				pressN += 1
	S.out.fx.clear()
	S.out.feed.clear()
	ok(stickN == 1 and pressN == 0, "T10: the stick's beam is refused with one cue on its tick (stick_refused horde_sig %d, press_refused horde_sig %d)" % [stickN, pressN])
	SimCore.dispose(S)


## T11: T9's presses late in a run (the clock moved on), where its rounding can leave a rush's last move a hair past the blow's tick: each
## blow still lands, a hit, at contact on its own tick (Encounter's trace, 2026-12-06: the blow was put off every tick, and runs slowed 1.6x).
func _t11() -> void:
	print("-- T11: late in a run, X still lands on its tick")
	for late in [300.0, 457.7, 611.3]:
		for d in [87.0, 120.0, 250.0]:
			_t9one(d, late)


## T12 (Simulation's G3, 2026-12-06, runs 814 and 934): a seat coming back is put beside the other seat, at its height, but never inside the ground:
## seat 0 stands low in a valley, 40 bh from ground well above it; seat 1 leaves and comes back there.
func _t12() -> void:
	print("-- T12: a seat coming back is never inside the ground")
	var S: SimState = _t7match()
	_t7step(S, 30)
	var A = S.fighters[0]
	var B = S.fighters[1]
	SimCore.toggleAI(S, 1)   # seat 1 leaves
	_t7step(S, 2)
	var off: float = float(SimHorde.data().respawn.spawnBh) * DirBands.BH
	var x0: float = -1.0
	var x: float = 0.0
	while x < SimConst.W:
		if WorldTerrain.groundY(S, SimWrap.wrap(x + off)) - WorldTerrain.groundY(S, x) > 300.0:
			x0 = x
			break
		x += 250.0
	ok(B.out and x0 >= 0.0, "T12: seat 1 away, and a valley 40 bh short of higher ground (at %.0f)" % x0)
	if x0 < 0.0:
		SimCore.dispose(S)
		return
	A.x = x0
	A.y = WorldTerrain.groundY(S, x0) + 10.0
	A.vx = 0.0
	A.vy = 0.0
	A.rush = null
	SimCore.toggleAI(S, 1)   # seat 1 comes back
	SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
	S.out.fx.clear()
	S.out.feed.clear()
	var inside: float = WorldTerrain.groundY(S, B.x) - B.y
	ok(not B.out and absf(SimWrap.sdx(A.x, B.x)) > off * 0.9, "T12: seat 1 is back, beside seat 0 (%.0f away)" % absf(SimWrap.sdx(A.x, B.x)))
	ok(inside <= 0.5, "T12: and not inside the ground (%.1f inside, seat 0 stands %.0f below that ground)" % [inside, WorldTerrain.groundY(S, B.x) - A.y])
	SimCore.dispose(S)


# ---- T13 to T15: the kept target -----------------------------------------------------------------------------------------------------

## The switch, for this process only (interrupts.json target.enabled).
func _tOn(on: bool) -> void:
	DirInterrupt.data().target.enabled = on


func _hOn(on: bool) -> void:
	DirInterrupt.data().target.hold.enabled = on


const BHU: float = 75.0   # a body height (DirBands.BH)


## The staged scene: one player (seat 0) free and still, high over the ground, facing `face`; the pack bodies as [dx, dy, kind] in body heights
## from it (kind 1 fodder, 2 bruiser), each still (reeling, no blow of its own); the other places away with none to come; every lane shut.
## A staged fodder falls to one blow whatever pack.fodder.worth says (the rows here stage falls and kept presses after them).
func _stage(bodies: Array, face: float = 1.0, two: bool = false, extra: Dictionary = {}) -> SimState:
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	su.merge(extra, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": not two}, su)
	for _t in range(40):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
	var R = S.horde
	R.rest = 0
	R.wave = maxi(R.wave, 1)
	R.mix = PackedInt32Array([0, 0, 0])
	R.up = 99
	var A = S.fighters[0]
	var x0: float = A.x
	var top: float = -INF
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(x0 + float(j) * 100.0)))
	var y0: float = top + 12.0 * BHU
	A.x = x0
	A.y = y0
	A.face = face
	for n in range(3):
		var k: int = SimHorde.seats + n
		var f = S.fighters[k]
		if n < bodies.size():
			var b: Array = bodies[n]
			var kind: int = int(b[2])
			SimHorde.fresh(S, k, String(SimHorde.packCfg(kind).fighter), SimWrap.wrap(x0 + float(b[0]) * BHU), y0 + float(b[1]) * BHU)
			f.out = false
			SimHorde.clearBody(f.hd)
			f.hd.kind = kind
			f.hd.worth = 1.0 if kind == 1 else float(SimHorde.packCfg(kind).worth)   # a staged fodder falls to one blow, as at toughness 1: these rows stage falls (the data's toughness is read by the seeded runs)
			S.horde.mark[k] = 0
		elif not f.out:
			DirHorde._away(S, k, "check")
	for i in range(R.lane.size()):
		R.lane[i] = S.tick + 100000
	_still(S)
	S.out.fx.clear()
	S.out.feed.clear()
	return S


## Every body still: the places reeling with no end, the seat free with nothing in hand, full body and energy.
func _still(S: SimState) -> void:
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			continue
		f.vx = 0.0
		f.vy = 0.0
		f.rush = null
		f.state = "free"
		f.stunTicks = 0
		if k >= SimHorde.seats:
			f.hd.phase = 5
			f.hd.t = S.tick + 100000
			f.hd.at = 0
		else:
			f.hd.at = 0
			f.hd.t = 0
			f.hd.buf = 0
			f.ki = 100.0
			f.hp = f.maxhp


## Seat 0's target: body k (its mark, kept), or nobody facing body `faceK` (k < 0).
func _aim(S: SimState, k: int, faceK: int = -1) -> void:
	var A = S.fighters[0]
	if k >= 0:
		S.horde.mark[0] = k
		DirHorde._ts(A, DirHorde.T_ON, 1)
	else:
		if faceK >= 0:
			S.horde.mark[0] = faceK
		DirHorde._ts(A, DirHorde.T_ON, 0)


## One tick with seat 0's intent i; this tick's events (the seat kept whole).
func _press(S: SimState, i: SimIntent) -> Array:
	S.fighters[0].hp = S.fighters[0].maxhp
	SimCore.step(S, [i, null, null, null, null])
	var ev: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	S.out.feed.clear()
	return ev


## Seat 0's cues of a kind in events: [text, source] each.
func _cues(ev: Array, kind: String) -> Array:
	var out: Array = []
	for e in ev:
		if e.type == "cue" and int(e.actor) == 0 and String(e.kind) == kind:
			out.append([String(e.text), String(e.source)])
	return out


## Where seat 0's press went: the body its blow started at (its mark at the press), "air" for a swing at the air, "" for nothing said.
func _went(S: SimState, ev: Array) -> String:
	for c in _cues(ev, "horde_blow"):
		if c[0] == "start":
			return "p%d" % int(S.horde.mark[0])
		if c[0] == "air":
			return "air"
	return ""


func _x() -> SimIntent:
	var i := SimIntent.new()
	i.light = true
	return i


## One press of X on a staged scene, the switch on and off: [where it went on, where off]. `setup` aims the target on the fresh scene.
func _both(bodies: Array, face: float, setup: Callable, i: SimIntent) -> Array:
	var r: Array = []
	for on in [true, false]:
		_tOn(on)
		var S := _stage(bodies, face)
		setup.call(S)
		r.append(_went(S, _press(S, i)))
		SimCore.dispose(S)
	_tOn(false)
	return r


func _t13() -> void:
	print("-- T13: the kept target, each surprise case against the switch off")
	# S1, the hop: a tough body kept in front, a weak one a step nearer behind. On: the press stays on the target. Off: the nearest.
	var r: Array = _both([[0.9, 0.0, 2], [-0.7, 0.0, 1]], 1.0, func(S): _aim(S, 2), _x())
	ok(r[0] == "p2" and r[1] == "p3", "T13 S1: the hop: a weak body a step nearer behind; X stays on the tough target (on %s; off, the control, %s)" % r)
	# S1, the second half: no target, no stick, one body 10 bh behind: on, a swing at the air; off, a lunge at it.
	r = _both([[-10.0, 0.0, 1]], 1.0, func(S): _aim(S, -1, 2), _x())
	ok(r[0] == "air" and r[1] == "p2", "T13 S1: nobody behind past 8 bh is picked with no target and no stick (on %s; off %s)" % r)
	# S2, the long jump the wrong way: trading with a body at 1.2 bh on the left, the stick pushed right, a body 12 bh right.
	var back := _x()
	back.mx = 1.0
	r = _both([[-1.2, 0.0, 1], [12.0, 0.0, 1]], -1.0, func(S): _aim(S, 2), back)
	ok(r[0] == "p2" and r[1] == "p3", "T13 S2: trading (target 1.2 bh), backing off right: the left stick doesn't re-pick (on %s; off %s)" % r)
	# past the trading distance the cone stands: target 4 bh left, the stick right at a body 12 bh right, on the line.
	r = _both([[-4.0, 0.0, 1], [12.0, 0.0, 1]], -1.0, func(S): _aim(S, 2), back)
	ok(r[0] == "p3", "T13 S2: past trading (target 4 bh), the stick picks the body on its line (on %s; off %s)" % r)
	# ... and only inside the cone: a body right but 53 degrees up is not pointed at.
	r = _both([[-4.0, 0.0, 1], [6.0, 8.0, 1]], -1.0, func(S): _aim(S, 2), back)
	ok(r[0] == "p2" and r[1] == "p3", "T13 S2: a body outside the 45-degree cone isn't pointed at: the target is kept (on %s; off, by side, %s)" % r)
	# S3, up and down count: no target, a body 6 bh up, a nearer one 3 bh to the side; the stick up.
	var up := _x()
	up.my = 1.0
	r = _both([[1.0, 6.0, 1], [3.0, 0.0, 1]], 1.0, func(S): _aim(S, -1, 3), up)
	ok(r[0] == "p2" and r[1] == "p3", "T13 S3: the stick up picks the body above (on %s; off, up ignored, %s)" % r)
	# S4, the right stick points: a flick left, the left stick leaning right, bodies 3 bh either side.
	var rs := SimIntent.new()
	rs.rsStart = true
	rs.rsHeld = true
	rs.rsDir = SimStrikeRead.LEFT
	rs.mx = 1.0
	r = _both([[-3.0, 0.0, 1], [3.0, 0.0, 1]], 1.0, func(S): _aim(S, -1, 3), rs)
	ok(r[0] == "p2" and r[1] == "p3", "T13 S4: a right-stick flick left goes left, the left stick leaning right (on %s; off %s)" % r)
	# ... and while trading the right stick still picks (the left stick wouldn't).
	r = _both([[1.0, 0.0, 1], [-3.0, 0.0, 1]], 1.0, func(S): _aim(S, 2), rs)
	ok(r[0] == "p3", "T13 S4: trading (target 1 bh right), a right-stick flick left picks the body on the left (on %s; off %s)" % r)
	_t13shot()
	_t13fall()
	_t13body()
	_t13string()
	_t13flick()
	_t13far()
	_t13flags()
	_t13partner()
	_t13shotMid()
	_t13band()
	_t13reach()
	_t13sweep()
	_t13edgeC()
	_t13between()
	_t13rules()
	_t13smash()


## S5, the shot at the wrong one: the target 4 bh behind, a body 6 bh in front, the stick toward it, RB with X. On: the bolt goes at the one
## pointed at. Off: at the target (the mark). And with no stick, on: at the target (kept).
func _t13shot() -> void:
	var tg: Array = []
	for c in [[true, 1.0], [false, 1.0], [true, 0.0]]:
		_tOn(c[0])
		var S := _stage([[-4.0, 0.0, 1], [6.0, 0.0, 1]], 1.0)
		_aim(S, 2)
		var i := SimIntent.new()
		i.mode = 1
		i.light = true
		i.mx = c[1]
		_press(S, i)
		var got: int = -1
		for _t in range(40):
			for sh in S.shots:
				if sh.owner == 0 and got < 0:
					got = sh.tgt
			if got >= 0:
				break
			_press(S, SimIntent.new())
		tg.append(got)
		SimCore.dispose(S)
	_tOn(false)
	ok(tg[0] == 3 and tg[1] == 2, "T13 S5: a shot is chosen at its own press: the stick toward the body in front (on, at p%d; off, at the punched p%d)" % [tg[0], tg[1]])
	ok(tg[2] == 2, "T13 S5: with no stick the shot goes at the target, kept (p%d)" % tg[2])


## S6, the quiet change: the target falls; a body 5 bh in front, a nearer one 2 bh behind. On: the target becomes the one in front, said once ("fall").
## Off: the mark moves to the nearest, unsaid. Then nobody in front within 8 bh: on, nobody, said; off, the nearest.
func _t13fall() -> void:
	var got: Array = []
	for c in [[true, 5.0], [false, 5.0], [true, 12.0], [false, 12.0]]:
		_tOn(c[0])
		var S := _stage([[1.0, 0.0, 1], [c[1], 0.0, 1], [-2.0, 0.0, 1]], 1.0)
		_aim(S, 2)
		DirHorde.fell(S, 2, 1)
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		ev.append_array(_press(S, SimIntent.new()))
		got.append([int(S.horde.mark[0]) if DirHorde.hasTarget(S.fighters[0]) or not c[0] else -1, _cues(ev, "horde_target")])
		SimCore.dispose(S)
	_tOn(false)
	ok(got[0][0] == 3 and got[0][1].size() == 1 and got[0][1][0][0] == "fall", "T13 S6: the target falls: the body in front within 8 bh, said once (on p%d %s)" % [got[0][0], str(got[0][1])])
	ok(got[1][0] == 4 and got[1][1].is_empty(), "T13 S6: the control: off, the mark moves to the nearest, behind, unsaid (p%d %s)" % [got[1][0], str(got[1][1])])
	ok(got[2][0] == -1 and got[2][1].size() == 1 and String(got[2][1][0][1]).split("|")[0] == "", "T13 S6: nobody in front within 8 bh: nobody, said (on %d %s; off p%d)" % [got[2][0], str(got[2][1]), got[3][0]])


## S7, the body language: the target faced, 1.5 bh in front, a nearer body behind. Each press goes at the body the fighter faces (on); off, behind it.
func _t13body() -> void:
	var side: Array = []
	for on in [true, false]:
		_tOn(on)
		var S := _stage([[1.5, 0.0, 2], [-0.8, 0.0, 2]], 1.0)
		_aim(S, 2)
		var A = S.fighters[0]
		var f0: float = A.face
		var w: String = _went(S, _press(S, _x()))
		var M = S.fighters[int(S.horde.mark[0])]
		side.append(SimWrap.sdx(A.x, M.x) * f0 if w.begins_with("p") else 0.0)
		SimCore.dispose(S)
	_tOn(false)
	ok(side[0] > 0.0 and side[1] < 0.0, "T13 S7: the press goes at the body the fighter faces (on, %.0f in front; off, %.0f: behind)" % side)


## S8, the jump after a knock-out: X twice at a fodder target 0.8 bh in front (the second kept); a body 10 bh off. The first blow fells the target:
## on, the kept press steps to nobody (none within 1.5 bh) and is dropped, said; off, it lunges at the far body. Then with a body 1.2 bh behind:
## on, the kept press steps to it.
func _t13string() -> void:
	var res: Array = []
	for c in [[true, 10.0], [false, 10.0], [true, -1.2]]:
		_tOn(c[0])
		var S := _stage([[0.8, 0.0, 1], [c[1], 0.0, 1]], 1.0)
		_aim(S, 2)
		var A = S.fighters[0]
		var x0: float = A.x
		var starts: Array = []
		var kept: int = 0
		var most: float = 0.0
		for t in range(60):
			var i := SimIntent.new()
			i.light = t == 0 or t == 2
			var ev: Array = _press(S, i)
			for cc in _cues(ev, "horde_blow"):
				if cc[0] == "start":
					starts.append(int(S.horde.mark[0]))
				elif cc[0] == "air" and cc[1] == "kept":
					kept += 1
			most = maxf(most, absf(SimWrap.sdx(x0, A.x)))
		res.append([starts, kept, most / BHU])
		SimCore.dispose(S)
	_tOn(false)
	ok(res[0][0] == [2] and res[0][1] == 1 and res[0][2] < 2.0, "T13 S8: the target falls to the first blow; the kept press finds nobody within 1.5 bh: dropped, said, no lunge (on: starts %s, dropped %d, moved %.1f bh)" % res[0])
	ok(res[1][0].size() == 2 and res[1][0][1] == 3 and res[1][2] > 5.0, "T13 S8: the control: off, the kept press lunges at the far body (starts %s, moved %.1f bh)" % [str(res[1][0]), res[1][2]])
	ok(res[2][0] == [2, 3] and res[2][1] == 0, "T13 S8: a body 1.2 bh behind: the kept press steps to it (on: starts %s)" % str(res[2][0]))


## The kept flick (Game Design, 2026-12-09): a right-stick flick made while a blow is on its way picks its body as it is made. (1) Trading a
## tough body A 0.8 bh in front, a flick left at B 4 bh behind before the blow lands, A standing: the next blow goes to B, said "point". Off (the
## control): to the nearest, A. (2) The same with the blow felling A (fodder): still to B. (3) A flick right at A itself, the blow fells A, a body
## 10 bh beyond A on the flick's line, nobody within 1.5 bh: a kept press as built, dropped, said ("kept"), no move. Off: a lunge at the far body.
## (4) A kept X keeps the target.
func _t13flick() -> void:
	var res: Array = []
	# [on, A's kind, the second body's dx, flick direction (0: X instead)]
	for c in [[true, 2, -4.0, SimStrikeRead.LEFT], [false, 2, -4.0, SimStrikeRead.LEFT], [true, 1, -4.0, SimStrikeRead.LEFT], [true, 1, 10.8, SimStrikeRead.RIGHT], [false, 1, 10.8, SimStrikeRead.RIGHT], [true, 2, -4.0, 0]]:
		_tOn(c[0])
		var S := _stage([[0.8, 0.0, c[1]], [c[2], 0.0, 1]], 1.0)
		_aim(S, 2)
		var A = S.fighters[0]
		var x0: float = A.x
		var starts: Array = []
		var pts: int = 0
		var kept: int = 0
		var most: float = 0.0
		for t in range(60):
			var i := SimIntent.new()
			i.light = t == 0 or (t == 2 and c[3] == 0)
			if t == 2 and c[3] != 0:
				i.rsStart = true
				i.rsHeld = true
				i.rsDir = c[3]
			var ev: Array = _press(S, i)
			for cc in _cues(ev, "horde_blow"):
				if cc[0] == "start":
					starts.append(int(S.horde.mark[0]))
				elif cc[0] == "air" and cc[1] == "kept":
					kept += 1
			for cc in _cues(ev, "horde_target"):
				if cc[0] == "point":
					pts += 1
			most = maxf(most, absf(SimWrap.sdx(x0, A.x)))
		res.append([starts, pts, kept, most / BHU])
		SimCore.dispose(S)
	_tOn(false)
	ok(res[0][0] == [2, 3] and res[0][1] == 1, "T13 flick (1): trading A, a flick at B mid-blow, A stands: the next blow goes to B, said (on: starts %s, point %d)" % [str(res[0][0]), res[0][1]])
	ok(res[1][0] == [2, 2], "T13 flick (1), the control: off, the kept flick goes to the nearest, A (starts %s)" % str(res[1][0]))
	ok(res[2][0] == [2, 3] and res[2][1] == 1, "T13 flick (2): the same, the blow fells A: the next blow still goes to B, said (starts %s, point %d)" % [str(res[2][0]), res[2][1]])
	ok(res[3][0] == [2] and res[3][2] == 1 and res[3][3] < 0.5, "T13 flick (3): a flick at A itself, the blow fells A, a body 10 bh beyond on the line: dropped, said, no move (starts %s, dropped %d, moved %.1f bh)" % [str(res[3][0]), res[3][2], res[3][3]])
	ok(res[4][0].size() == 2 and res[4][0][1] == 3 and res[4][3] > 5.0, "T13 flick (3), the control: off, the kept press lunges at the far body (starts %s, moved %.1f bh)" % [str(res[4][0]), res[4][3]])
	ok(res[5][0] == [2, 2] and res[5][1] == 0, "T13 flick (4): a kept X keeps the target (starts %s)" % str(res[5][0]))


## The enemy on you (Game Design, 2026-12-09): the target past the reach (20 bh in front), a body 1.5 bh behind, X with no stick: it hits that body,
## which becomes the target, said "press". The control: the body at 2.5 bh: a swing at the air, the target kept.
func _t13far() -> void:
	var res: Array = []
	for nd in [-1.5, -2.5]:
		_tOn(true)
		var S := _stage([[20.0, 0.0, 2], [nd, 0.0, 1]], 1.0)
		var A = S.fighters[0]
		var far: float = maxf(20.0, DirHorde.lungeReach(S) / BHU + 1.5)
		S.fighters[2].x = SimWrap.wrap(A.x + far * BHU)
		_aim(S, 2)
		var ev: Array = _press(S, _x())
		res.append([_went(S, ev), _cues(ev, "horde_target"), DirHorde.hasTarget(A), int(S.horde.mark[0]), far])
		SimCore.dispose(S)
	_tOn(false)
	ok(res[0][0] == "p3" and res[0][1].size() == 1 and res[0][1][0][0] == "press", "T13 far: the target %.1f bh off, a body 1.5 bh behind, X: it hits that body, said (%s %s)" % [res[0][4], res[0][0], str(res[0][1])])
	ok(res[1][0] == "air" and res[1][1].is_empty() and res[1][2] and res[1][3] == 2, "T13 far, the control: the body at 2.5 bh: a swing at the air, the target kept (%s, target p%d)" % [res[1][0], res[1][3]])


## The change's two facts for sound and rumble (the EP, from the stand-in's target-feel-spec.md): a horde_target cue's source is keys|had|own.
## had: the stick up at a body with no target says 0; at another body with a target 4 bh off, 1. own: X fells a fodder target, the fall says 1;
## a kept press stepping 1.2 bh on says 1, and felling that body too, 1 again; a fall someone else made (the check's), 0.
func _t13flags() -> void:
	var had: Array = []
	for c in [[-1, [1.0, 6.0, 1], [3.0, 0.0, 1]], [2, [-4.0, 0.0, 1], [6.0, 0.0, 1]]]:
		_tOn(true)
		var S := _stage([c[1], c[2]], 1.0)
		if c[0] >= 0:
			_aim(S, c[0])
		else:
			_aim(S, -1, 3)
		var i := _x()
		if c[0] >= 0:
			i.mx = 1.0
		else:
			i.my = 1.0
		var cs: Array = _cues(_press(S, i), "horde_target")
		had.append(String(cs[0][0]) + " " + String(cs[0][1]) if cs.size() == 1 else str(cs))
		SimCore.dispose(S)
	ok(had[0] == "point p3|0|0" and had[1] == "point p4|1|0", "T13 flags: had, from nobody 0 (%s), from another enemy 1 (%s)" % had)
	var own: Array = []
	for c in [[false, [[0.8, 0.0, 1], [10.0, 0.0, 1]]], [true, [[0.8, 0.0, 1], [-1.2, 0.0, 1]]], [false, [[0.8, 0.0, 1], [4.0, 0.0, 1]]]]:
		_tOn(true)
		var S := _stage(c[1], 1.0)
		_aim(S, 2)
		var fs: Array = []
		if own.size() == 2:
			DirHorde.fell(S, 2, 1)   # (someone else's)
			fs.append_array(_cues(S.out.fx, "horde_target"))
			S.out.fx.clear()
		else:
			for t in range(40):
				var i := SimIntent.new()
				i.light = t == 0 or (t == 2 and c[0])
				fs.append_array(_cues(_press(S, i), "horde_target"))
		var line: String = ""
		for f in fs:
			line += String(f[0]) + " " + String(f[1]) + "; "
		own.append(line)
		SimCore.dispose(S)
	_tOn(false)
	ok(own[0] == "fall |1|1; " and own[1] == "fall p4|1|1; fall |1|1; " and own[2] == "fall p4|1|0; ", "T13 flags: own, the player's own blow fells the target 1 (%s), its kept press steps on 1, then fells that one too (%s), someone else's fall 0 (%s)" % own)


## Finding 1 (the EP, from the stand-in's reading of cut 2): two players. Seat 0 targets B, a fodder body 3 bh in front, and throws X (a lunge)
## with X kept; seat 1, beside B, fells it first; the fall's rule hands seat 0 the body 5 bh in front, and nobody is within 1.5 bh of it. On: the
## kept press is dropped (said "kept"), and seat 0 doesn't move after its blow whiffs. Off (the control): the kept press lunges at that body.
func _t13partner() -> void:
	var res: Array = []
	for on in [true, false]:
		_tOn(on)
		var S := _stage([[3.0, 0.0, 1], [5.0, 0.0, 1]], 1.0, true)
		_aim(S, 2)
		var A = S.fighters[0]
		var Q = S.fighters[1]
		Q.x = SimWrap.wrap(S.fighters[2].x + 0.7 * BHU)
		Q.y = S.fighters[2].y
		Q.face = -1.0
		S.horde.mark[1] = 2
		if on:
			DirHorde._ts(Q, DirHorde.T_ON, 1)
		var xw: float = INF
		var after: float = 0.0
		var starts: Array = []
		var kept: int = 0
		var fellBy: int = -1
		for t in range(70):
			var i0 := SimIntent.new()
			i0.light = t == 0 or t == 2
			var i1 := SimIntent.new()
			i1.light = t == 0
			for s in range(2):
				S.fighters[s].hp = S.fighters[s].maxhp
			SimCore.step(S, [i0, i1, null, null, null])
			for e in S.out.fx:
				if e.type == "cue" and int(e.actor) == 0 and String(e.kind) == "horde_blow":
					if String(e.text) == "start":
						starts.append(int(S.horde.mark[0]))
					elif String(e.text) == "whiff":
						xw = A.x
					elif String(e.text) == "air" and String(e.source) == "kept":
						kept += 1
				if e.type == "damage" and int(e.victim) == 2 and fellBy < 0:
					fellBy = int(e.attacker)
			S.out.fx.clear()
			S.out.feed.clear()
			if xw != INF:
				after = maxf(after, absf(SimWrap.sdx(xw, A.x)) / BHU)
		res.append([starts, kept, after, fellBy, xw != INF])
		SimCore.dispose(S)
	_tOn(false)
	ok(res[0][3] == 1 and res[0][4] and res[0][0] == [2] and res[0][1] == 1 and res[0][2] < 0.05, "T13 partner: seat 1 fells seat 0's target first (by %d); seat 0's blow whiffs and its kept press, with only a body the fall handed it 5 bh off, is dropped, said, no move (starts %s, dropped %d, moved %.2f bh after)" % [res[0][3], str(res[0][0]), res[0][1], res[0][2]])
	ok(res[1][4] and res[1][0].size() == 2 and res[1][0][1] == 3 and res[1][2] > 0.5, "T13 partner, the control: off, the kept press lunges at that body (starts %s, moved %.1f bh after)" % [str(res[1][0]), res[1][2]])


## The other side of finding 1: a target the player's own press chose mid-blow still takes the kept press. Seat 0 targets B, a fodder body 3 bh in
## front, throws X (a lunge) with X kept, then RB with X and the stick back at C, a tough body 5 bh behind: the shot points the target at C. The
## blow fells B; the kept press goes to C (the player chose it), not the 1.5 bh step.
func _t13shotMid() -> void:
	_tOn(true)
	var S := _stage([[3.0, 0.0, 1], [-5.0, 0.0, 2]], 1.0)
	_aim(S, 2)
	var starts: Array = []
	var pts: int = 0
	for t in range(70):
		var i := SimIntent.new()
		i.mode = 0
		i.light = t == 0 or t == 1
		if t == 2:
			i.mode = 1
			i.light = true
			i.mx = -1.0
		var ev: Array = _press(S, i)
		for cc in _cues(ev, "horde_blow"):
			if cc[0] == "start":
				starts.append(int(S.horde.mark[0]))
		for cc in _cues(ev, "horde_target"):
			if cc[0] == "point":
				pts += 1
	SimCore.dispose(S)
	_tOn(false)
	ok(starts == [2, 3] and pts == 1, "T13 shot mid-blow: the shot points the target at the body behind; the blow fells its own; the kept press goes to the one chosen (starts %s, point %d)" % [str(starts), pts])


## Finding 2 (Game Design, 2026-12-09): inside the cone a farther body beats a nearer one only if it is more on the line by more than tieBh; among
## the bodies within tieBh of the best line, the nearest to the fighter. The target's near tie comes first. The stick right, no stick pushed past
## trading. (1) No target; a body 1 bh away 0.4 bh off the line, one 12 bh away 0.2 off: the near one. The control, tieBh 0 (the old pick,
## nearest the line): the far one, a 12 bh lunge. (2) 3 bh away 1.5 off, against 10 bh away 0.2 off: the far one (pointing still reaches past).
## (3) The target 5 bh away 0.3 off, a body 1 bh away 0.6 off: the target is kept. The control, no target: the 1 bh body.
func _t13band() -> void:
	var tie0: float = float(DirInterrupt.data().target.tieBh)
	var res: Array = []
	# [bodies, target (-1 nobody), tieBh]
	for c in [[[[0.917, 0.4, 1], [11.998, 0.2, 1]], -1, tie0], [[[0.917, 0.4, 1], [11.998, 0.2, 1]], -1, 0.0], [[[2.6, 1.5, 1], [9.998, 0.2, 1]], -1, tie0],
			[[[4.99, 0.3, 2], [0.8, 0.6, 1]], 2, tie0], [[[4.99, 0.3, 2], [0.8, 0.6, 1]], -1, tie0]]:
		_tOn(true)
		DirInterrupt.data().target.tieBh = c[2]
		var S := _stage(c[0], 1.0)
		if c[1] >= 0:
			_aim(S, c[1])
		else:
			_aim(S, -1, 2)
		var A = S.fighters[0]
		var x0: float = A.x
		var i := _x()
		i.mx = 1.0
		var ev: Array = _press(S, i)
		var went: String = _went(S, ev)
		var pts: int = 0
		for cc in _cues(ev, "horde_target"):
			if cc[0] == "point":
				pts += 1
		var most: float = 0.0
		for _t in range(40):
			_press(S, SimIntent.new())
			most = maxf(most, absf(SimWrap.sdx(x0, A.x)) / BHU)
		res.append([went, pts, most])
		SimCore.dispose(S)
	DirInterrupt.data().target.tieBh = tie0
	_tOn(false)
	ok(res[0][0] == "p2" and res[1][0] == "p3" and res[1][2] > 9.0, "T13 band (1): 1 bh away 0.4 off against 12 bh away 0.2 off: the near one (%s); the control, tieBh 0: the far one, a %.1f bh lunge (%s)" % [res[0][0], res[1][2], res[1][0]])
	ok(res[2][0] == "p3", "T13 band (2): 3 bh away 1.5 off against 10 bh away 0.2 off: the far one (%s)" % res[2][0])
	ok(res[3][0] == "p2" and res[3][1] == 0 and res[4][0] == "p3", "T13 band (3): the target 5 bh away 0.3 off, a body 1 bh away 0.6 off: the target kept (%s, point %d); the control, no target: the 1 bh body (%s)" % [res[3][0], res[3][1], res[4][0]])


## Finding 3 (Game Design, 2026-12-09: "The near tie keeps your target only while your target is within the press's reach"). (1) The target 20
## bh right on the stick's line, a body 5 bh right on the line, the stick right, X: the 5 bh body, said "point" (the third cut swung at the air).
## (2) The control: the same scene with no stick: a swing at the air, the target kept. (3) The target 10 bh off on the line instead, in reach: the
## near tie keeps it, and the press goes at it.
func _t13reach() -> void:
	var res: Array = []
	for c in [[20.0, 1.0], [20.0, 0.0], [10.0, 1.0]]:
		_tOn(true)
		var S := _stage([[c[0], 0.0, 2], [5.0, 0.0, 1]], 1.0)
		_aim(S, 2)
		var i := _x()
		i.mx = c[1]
		var ev: Array = _press(S, i)
		var cs: Array = _cues(ev, "horde_target")
		res.append([_went(S, ev), cs[0][0] if cs.size() == 1 else str(cs), DirHorde.hasTarget(S.fighters[0]) and int(S.horde.mark[0]) == 2])
		SimCore.dispose(S)
	_tOn(false)
	ok(res[0][0] == "p3" and res[0][1] == "point", "T13 reach (1): the target 20 bh right on the line, a body 5 bh on it, the stick right, X: the 5 bh body, said (%s, %s)" % [res[0][0], res[0][1]])
	ok(res[1][0] == "air" and res[1][1] == "[]" and res[1][2], "T13 reach (2), the control: the same with no stick: a swing at the air, the target kept (%s, %s, kept %s)" % res[1])
	ok(res[2][0] == "p2", "T13 reach (3): the target 10 bh off, in reach: the near tie keeps it, and the press goes at it (%s)" % res[2][0])


## A staged sweep (the EP's cheap insurance): the target past reach (20 bh, 2 degrees above the line ahead), the stick in each of the 8
## directions, one more body 1.5 or 5 bh off, inside the stick's cone (15 degrees off its line) or out of it (90 degrees off). Each case must
## come out as the rule says, worked out here from the geometry alone: inside the cone, pointed at the body; out of it, within tradeBh (1.5 bh),
## the enemy on you (press); out of it at 5 bh, a swing at the air with the target kept. Never the far target, never anything else.
func _t13sweep() -> void:
	_tOn(true)
	var bad: Array = []
	var tally: Dictionary = {"point": 0, "press": 0, "air": 0}
	for k in range(8):
		var d: float = float(k) * PI / 4.0
		for inside in [true, false]:
			for r in [1.5, 5.0]:
				var a: float = d + (deg_to_rad(15.0) if inside else PI / 2.0)
				var S := _stage([[20.0 * cos(deg_to_rad(2.0)), 20.0 * sin(deg_to_rad(2.0)), 2], [r * cos(a), r * sin(a), 1]], 1.0)
				_aim(S, 2)
				var i := _x()
				i.mx = cos(d)
				i.my = sin(d)
				var ev: Array = _press(S, i)
				var c: Array = _cues(ev, "horde_target")
				var got: String = _went(S, ev)
				var want: String = "point" if inside else ("press" if r <= 2.0 else "air")
				var seen: String = ("air" if got == "air" and c.is_empty() and DirHorde.hasTarget(S.fighters[0]) and int(S.horde.mark[0]) == 2 else
						(String(c[0][0]) if got == "p3" and c.size() == 1 else "?" + got + str(c)))
				if seen != want:
					bad.append("stick %d deg, body %s at %.1f bh: %s, wanted %s" % [k * 45, "in" if inside else "out", r, seen, want])
				else:
					tally[want] += 1
				SimCore.dispose(S)
	_tOn(false)
	ok(bad.is_empty(), "T13 sweep: the target past reach, the stick in 8 directions, a body in or out of the cone at 1.5 or 5 bh: all 32 as the rule says (pointed %d, the enemy on you %d, a swing at the air with the target kept %d) %s" % [tally.point, tally.press, tally.air, str(bad)])


## Edge (c) (the EP, from reading cut 3): a shot mid-blow points the target at C; the partner fells C; the fall's rule hands the next body in
## front, D; the blow's own body B stands. Cut 3 threw the kept press at D (its last branch didn't ask whether the player chose the target). Seat 0
## on B, a tough body 3 bh in front, throws X (a lunge) with X kept; RB with X and the stick back points at C, a tough body 5 bh behind (the
## fighter turns to it); C falls to someone else; D, 6.5 bh behind, is handed over. On: the kept press is dropped, said. The control: the same
## scene with the shot pointed at D itself and nobody falling: the kept press goes to D (the player chose it).
func _t13edgeC() -> void:
	var res: Array = []
	for chosen in [false, true]:
		_tOn(true)
		var S := _stage([[3.0, 0.0, 2], [-5.0, 0.0, 2], [-6.5, 0.3, 2]], 1.0)
		_aim(S, 2)
		var starts: Array = []
		var kept: int = 0
		var fellAt: int = -1
		for t in range(70):
			var i := SimIntent.new()
			i.mode = 0
			i.light = t == 0 or t == 1
			if t == 2:
				i.mode = 1
				i.light = true
				i.mx = -1.0
				if chosen:
					i.my = 0.3 / 6.5   # (on D's line, nearer it than C's)
			if t == 3 and not chosen and S.fighters[0].hd.at > S.tick:
				DirHorde.fell(S, 3, 1)   # C falls to someone else, the blow on B still on its way
				fellAt = t
				S.out.fx.clear()
			if chosen and t == 2:
				S.fighters[3].x = SimWrap.wrap(S.fighters[0].x - 12.0 * BHU)   # (C out of the way: the shot points at D)
			var ev: Array = _press(S, i)
			for cc in _cues(ev, "horde_blow"):
				if cc[0] == "start":
					starts.append(int(S.horde.mark[0]))
				elif cc[0] == "air" and cc[1] == "kept":
					kept += 1
		res.append([starts, kept, fellAt])
		SimCore.dispose(S)
	_tOn(false)
	ok(res[0][2] == 3 and res[0][0] == [2] and res[0][1] == 1, "T13 edge (c): the shot chose C, the partner fells C, the fall hands D, B stands: the kept press is dropped, said (starts %s, dropped %d)" % [str(res[0][0]), res[0][1]])
	ok(res[1][0] == [2, 4], "T13 edge (c), the control: the shot chose D itself: the kept press goes to D (starts %s)" % str(res[1][0]))


## S13, between waves: every body away, the breather running. RB with X: on, refused and said (horde_none), no shot; off, a shot at a body that isn't
## in the fight.
func _t13between() -> void:
	var res: Array = []
	for on in [true, false]:
		_tOn(on)
		var S := _stage([[1.0, 0.0, 1]], 1.0)
		_aim(S, 2)
		DirHorde.fell(S, 2, 1)
		S.horde.up = 0
		S.horde.rest = 600
		_press(S, SimIntent.new())
		var i := SimIntent.new()
		i.mode = 1
		i.light = true
		var ev: Array = _press(S, i)
		var none: int = 0
		for c in _cues(ev, "press_refused"):
			if c[1] == "horde_none":
				none += 1
		var shot: int = -2
		for _t in range(40):
			for sh in S.shots:
				if sh.owner == 0 and shot == -2:
					shot = sh.tgt
			_press(S, SimIntent.new())
		var gone: bool = shot >= 0 and S.fighters[shot].out
		res.append([none, shot, gone])
		SimCore.dispose(S)
	_tOn(false)
	ok(res[0][0] == 1 and res[0][1] == -2, "T13 S13: between waves a shot press is refused, said, and nothing is fired (horde_none %d, shot %d)" % [res[0][0], res[0][1]])
	ok(res[1][1] >= 0 and res[1][2], "T13 S13: the control: off, the shot flies at p%d, which isn't in the fight (%s)" % [res[1][1], str(res[1][2])])


## A press while the target is a smash on its way, the stick down and nobody near: a swing at the air, the target kept, nothing said, and held on it flies
## after nobody (rulings-2026-12-21 section 2, point 1: "another body in reach, or nothing"). As before 28 December it turned to the nearest body, 30 bh
## off, which was the target from then on with no word (T14, seed 7). The broken body flies in a flight slot, as in Orb's state: left in its place
## (main's data) it would be the nearest body itself, and the old turn turned to nobody else.
func _t13smash() -> void:
	var res: Array = []
	for old in [false, true]:
		_tOn(true)
		_hOn(true)
		var S := _stage([[2.0, 0.0, 1], [30.0, 0.0, 1]], 1.0, false, {"juggle": true, "hordeFlight": true})
		_t40press(S, SimHorde.seats, 1)
		var k: int = _t40body(S)
		if k < 0:
			res.append(["nobody broken"])
			SimCore.dispose(S)
			continue
		var A = S.fighters[0]
		var M = S.fighters[k]
		_aim(S, k)
		DirLaunch.doLaunch(S, A, M, {"name": "BUILDING SMASH", "ux": 0.8, "uy": 0.6}, 1500.0)
		DirHorde._ts(M, DirHorde.T_JSP, M.flightHits + 1)
		_press(S, SimIntent.new())
		var flies: bool = DirHorde.hasTarget(A) and int(S.horde.mark[0]) == k and DirHorde._gone(M) and not DirHorde._keptBroken(S, A)
		DirHorde.turnsForTests = old
		var i := SimIntent.new()
		i.mode = 0
		i.light = true
		i.lightHeld = true
		i.my = -1.0
		var ev: Array = _press(S, i)
		var went: String = _went(S, ev)
		var mark: int = int(S.horde.mark[0])
		var said: int = _cues(ev, "horde_target").size()
		var go: int = 0
		i = SimIntent.new()
		i.mode = 0
		i.lightHeld = true
		i.my = -1.0
		for _t in range(int(DirInterrupt.data().target.hold.ticks) + 4):   # held on, the smash still flying
			for c in _cues(_press(S, i), "horde_hold"):
				go += 1 if c[0] == "go" else 0
		DirHorde.turnsForTests = false
		res.append([flies, went, mark == k, said, go, DirHorde.hasTarget(A)])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	ok(res[0].size() == 6 and res[0][0] and res[0][1] == "air" and res[0][2] and res[0][3] == 0 and res[0][4] == 0,
		"T13 a press while the target is a smash on its way, nobody near: a swing at the air, the target kept, nothing said, and held on it flies after nobody ([it was one, went, kept, said, flights, has a target] %s)" % str(res[0]))
	ok(res[1].size() == 6 and res[1][0] and not res[1][2] and res[1][3] == 0, "T13 the control: before 28 December the nearest body, 30 bh off, became the target with no word (%s)" % str(res[1]))


## The rule's other rows (on): the near tie, the near step's "in front first", the leash, escape, a dodge, a pack blow landing.
func _t13rules() -> void:
	_tOn(true)
	var st := _x()
	st.mx = 1.0
	# the near tie: target 3 bh right and 0.5 up; a body on the stick's line 0.3 bh nearer it: kept. Then the target 1.5 up, a body on the line: picked.
	var S := _stage([[3.0, 0.5, 1], [6.0, 0.2, 1]], 1.0)
	_aim(S, 2)
	var w1: String = _went(S, _press(S, st))
	SimCore.dispose(S)
	S = _stage([[3.0, 1.5, 1], [7.0, 0.0, 1]], 1.0)
	_aim(S, 2)
	var ev: Array = _press(S, st)
	var w2: String = _went(S, ev)
	var c2: Array = _cues(ev, "horde_target")
	SimCore.dispose(S)
	ok(w1 == "p2" and w2 == "p3" and c2.size() == 1 and c2[0][0] == "point", "T13: a near tie keeps the target (0.3 bh nearer the line: %s); nearer by 1.5 bh picks, said (%s %s)" % [w1, w2, str(c2)])
	# the near step, no target: a body 3 bh behind, one 6 bh in front: the one in front first. With the one in front 10 bh off: the one behind.
	S = _stage([[-3.0, 0.0, 1], [6.0, 0.0, 1]], 1.0)
	_aim(S, -1, 3)
	var n1: String = _went(S, _press(S, _x()))
	SimCore.dispose(S)
	S = _stage([[-3.0, 0.0, 1], [10.0, 0.0, 1]], 1.0)
	_aim(S, -1, 3)
	var n2: String = _went(S, _press(S, _x()))
	SimCore.dispose(S)
	ok(n1 == "p3" and n2 == "p2", "T13: no target: the nearest within 8 bh, the one in front first (%s), else the nearest behind within 8 (%s)" % [n1, n2])
	# the leash: 31 bh from the target, nobody, said.
	S = _stage([[3.0, 0.0, 1]], 1.0)
	_aim(S, 2)
	S.fighters[0].x = SimWrap.wrap(S.fighters[2].x - 31.0 * BHU)
	ev = _press(S, SimIntent.new())
	var lc: Array = _cues(ev, "horde_target")
	ok(not DirHorde.hasTarget(S.fighters[0]) and lc.size() == 1 and lc[0][0] == "leash", "T13: past the leash (31 bh), nobody, said (%s)" % str(lc))
	SimCore.dispose(S)
	# a dodge keeps it (there is no Escape press: running past the leash lets it go, the row above).
	S = _stage([[3.0, 0.0, 1]], 1.0)
	_aim(S, 2)
	var dg := SimIntent.new()
	dg.dodge = true
	ev = _press(S, dg)
	ok(DirHorde.hasTarget(S.fighters[0]) and _cues(ev, "horde_target").is_empty(), "T13: a dodge keeps the target")
	SimCore.dispose(S)
	# a pack blow landing on the player never changes the target.
	var rk: bool = bool(SimHorde.data().play.rear.enabled)
	SimHorde.data().play.rear["enabled"] = false   # (the blow comes from 1 bh behind, unwarned: with the rear third on, judged on arrival, it would miss; T29 is that rule's row)
	S = _stage([[3.0, 0.0, 2], [-1.0, 0.0, 1]], 1.0)
	_aim(S, 2)
	var P = S.fighters[3]
	P.hd.phase = 3
	P.hd.ln = -1
	P.hd.at = S.tick + 1
	S.horde.mark[3] = 0
	var hit: int = 0
	for _t in range(3):
		for e in _press(S, SimIntent.new()):
			if e.type == "damage" and int(e.attacker) == 3 and int(e.victim) == 0:
				hit += 1
	ok(hit == 1 and DirHorde.hasTarget(S.fighters[0]) and int(S.horde.mark[0]) == 2, "T13: a pack blow lands on the player (%d) and the target stays (p%d)" % [hit, int(S.horde.mark[0])])
	SimCore.dispose(S)
	SimHorde.data().play.rear["enabled"] = rk
	_tOn(false)


## T14's pad, in 30-tick turns: a turn leaning the left stick one of eight ways (it flies off that way, pressing X once with the stick held), then
## a turn with the stick at rest mashing X five times a second (where today's pick hops to whoever is nearest); far from every body it flies
## back at the nearest instead. Y and RB with X now and then, a right-stick flick, a dodge, and escape now and then. The same every run.
func _roamer(S: SimState, s: int, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[s]
	var M = _near(S, s)
	var ph: int = (t / 30) % 16
	i.mode = 0   # (the layer is kept from tick to tick: RB is let go but on its own tick below)
	if M != null and DirBands.dist(a, M) > 12.0 * BHU:
		i.mx = 1.0 if SimWrap.sdx(a.x, M.x) > 0.0 else -1.0
		i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = DirBands.dist(a, M) > 20.0 * BHU
	elif ph % 2 == 0:
		i.mx = cos(float(ph / 2) * PI / 4.0)
		i.my = sin(float(ph / 2) * PI / 4.0)
		i.light = t % 30 == 20
	else:
		i.light = t % 12 == 0
	i.heavy = t % 47 == 5
	if t % 89 == 3:
		i.mode = 1
		i.light = true
	if t % 131 == 7:
		i.rsStart = true
		i.rsHeld = true
		i.rsDir = 1 + (t / 131) % 4
	elif t % 131 == 8:
		i.rsRelease = true
		i.rsDir = 1 + (t / 131) % 4
	i.dodge = t % 97 == 11
	return i


## The holder (T16): the roamer's play for 60 ticks in 240; then flying away from the nearest body (the dash) until no body is within the
## lunge's reach, or tick 180 of the cycle; then X pressed and held 6 to 42 ticks (by the cycle), the stick at rest, toward the nearest body or
## away, now and then with a dodge or a guard in the hold; then nothing to the cycle's end. Its press tick is kept per seat (_hp, reset per run).
var _hp: Array = [-1, -1]


func _holder(S: SimState, s: int, t: int) -> SimIntent:
	var c: int = t % 240
	var n: int = t / 240
	if c < 60:
		_hp[s] = -1
		return _roamer(S, s, t)
	var i := SimIntent.new()
	i.mode = 0
	var a = S.fighters[s]
	var M = _near(S, s)
	var dir: float = 1.0 if M == null or SimWrap.sdx(a.x, M.x) > 0.0 else -1.0
	if _hp[s] < 0:
		if c < 180 and M != null and DirBands.dist(a, M) <= DirHorde.lungeReach(S) * 1.02:
			i.mx = -dir
			i.dash = true
			return i
		_hp[s] = t
	var k: int = t - _hp[s]
	var h: int = 6 + (n % 7) * 6
	if k < h:
		i.lightHeld = true
		i.light = k == 0
		var st: int = n % 3
		i.mx = 0.0 if st == 0 else (dir if st == 1 else -dir)
		if n % 5 == 4 and k == 15:
			i.dodge = true
		if n % 5 == 2 and k == 18:
			i.guard = true
			i.guardPress = true
	return i


## One seeded run with the roamer, opening on wave `wave`: every change of a seat's target over the run, by cause. Switch on: each of the tick's
## horde_target cues is checked against what the tick shows, in order (point: a press with a stick pushed or a kept flick's own body; press: a
## press taking a target from nobody or the enemy on you; fall: the target before it is out of the fight, or the kept press's blow body is (its
## 1.5 bh step, from nobody or from a target the fall's rule handed over: counted "kept", and then the new target must be within stringStepBh
## of the player, or nobody); leash: past
## target.leashBh from it; escape: the escape press), and the cues must end on the seat's target as it stands; a change with no cue is silent.
## Switch off (the control: a seat's mark is its target, nothing said): a change of mark is explained by its body's fall, or by a press with the
## stick pushed; any other is not.
func _changes(seed: int, two: bool, ticks: int, on: bool, wave: int) -> Dictionary:
	return _changesOn(seed, two, ticks, wave) if on else _changesOff(seed, two, ticks, wave)


## The gap from seat A to body M as the leash read it this tick. The leash is read before a hold's first step, which the director makes on the same
## tick, so where that step was made it is taken back: straight away from the body the hold flies after, by the first step's length.
func _gapAtLeash(S: SimState, A, M, mayStart: bool) -> float:
	if not mayStart or DirHorde._tg(A, DirHorde.T_GO) != 1 or DirHorde._tg(A, DirHorde.T_HT) == 0:
		return DirBands.dist(A, M)
	var h: Dictionary = DirInterrupt.data().target.hold
	var T = S.fighters[DirHorde._tg(A, DirHorde.T_HT) - 1]
	var dx: float = SimWrap.sdx(A.x, T.x)
	var dy: float = T.y - A.y
	var u: float = SimShots.flatOut(S, A) * float(h.speedMul) * minf(1.0, 1.0 / float(maxi(1, int(h.easeTicks)))) * SimConst.DT / maxf(1.0, SimDetMath.hypot(dx, dy))
	return SimDetMath.hypot(SimWrap.sdx(SimWrap.wrap(A.x - dx * u), M.x), M.y - (A.y - dy * u))


func _changesOn(seed: int, two: bool, ticks: int, wave: int, hold: bool = false, blind: bool = false) -> Dictionary:
	_tOn(true)
	_hOn(hold)
	DirHorde.holdBlind = blind
	_hp = [-1, -1]
	var r := {"point": 0, "fall": 0, "leash": 0, "escape": 0, "press": 0, "kept": 0, "unexplained": 0, "silent": 0, "airNear": 0, "pressFar": 0, "first": "",
			"hold": 0, "onYou": 0, "chaseTicks": 0, "chaseNoHold": 0, "notOwn": 0, "fellLate": 0, "wrongWay": 0, "tooFast": 0, "byGround": 0, "overHalf": 0, "flights": 0, "startNear": 0, "holdsDue": 0, "nowhere": 0,
			"holdHits": 0, "lockTicks": 0, "arrivals": 0, "secondBlows": 0, "stops": {}, "firstHold": ""}
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	S.horde.wave = wave - 1   # (the check's: the run opens on wave `wave`, its tough bodies and quick ones among the fodder)
	var lsh: float = float(DirInterrupt.data().target.leashBh) * BHU
	var trade: float = float(DirInterrupt.data().target.tradeBh) * BHU
	var step: float = float(DirInterrupt.data().target.stringStepBh) * BHU
	var hticks: int = int(DirInterrupt.data().target.hold.ticks)
	var hs: Array = []   # hold to go, per seat (_holdTally): pressT, the latest fresh swing at the air still held (the take's and the due press's explanation)
	for _s in range(2):
		hs.append({"pressT": -1, "airT": -1, "spoilt": false, "tgtAt": -1, "lock": false, "spent": false})
	for t in range(ticks):
		var ins: Array = [_holder(S, 0, t) if hold else _roamer(S, 0, t), (_holder(S, 1, t + 37) if hold else _roamer(S, 1, t + 37)) if two else null, null, null, null]
		var was: Array = []
		for s in range(2):
			var A = S.fighters[s]
			var Mk = S.fighters[S.horde.mark[s]]
			was.append([A.out, DirHorde.hasTarget(A), int(S.horde.mark[s]), A.hd.buf, DirHorde._tg(A, DirHorde.T_BLOW), DirHorde._tg(A, DirHorde.T_FLICK),
					A.x, A.y, DirHorde._tg(A, DirHorde.T_GO), DirBands.dist(A, Mk), Mk.x, Mk.y, A.hd.taken, DirHorde._tg(A, DirHorde.T_HOLD),
					DirFinish.holding(A) and DirHorde._tg(A, DirFinish.F_HK) & 13 != 0, DirHorde._tg(A, DirHorde.T_KBUF),
					"phase %d, a set piece %d, open %d, being slammed %d" % [Mk.hd.phase if Mk.hd != null else -1, DirHorde._tg(Mk, DirHorde.T_JSP), DirHorde._tg(Mk, DirHorde.T_JOK), DirHorde._tg(Mk, DirHorde.T_JSB)]])   # (14 and 15: a press kept in a finish's stop, a blow (1) or a shot (4 and 8), and its direction)
		for s in range(2):
			S.fighters[s].hp = S.fighters[s].maxhp
		var pre: Array = []   # every body where it stood before the step: a press's choice is made on those, and the tick's moves come after it
		for q in range(S.fighters.size()):
			pre.append([S.fighters[q].x, S.fighters[q].y, S.fighters[q].z])
		SimCore.step(S, ins)
		for s in range(2):
			var A = S.fighters[s]
			var w: Array = was[s]
			if w[0] or A.out or S.horde.over != 0:
				continue
			var has: bool = DirHorde.hasTarget(A)
			var mk: int = int(S.horde.mark[s])
			for e in S.out.fx:
				if e.type == "cue" and int(e.actor) == s and String(e.kind) == "horde_blow" and String(e.text) == "air" and String(e.source) == "":
					var M = _near(S, s)
					if M != null and DirBands.dist(A, M) <= 2.0 * BHU:
						r.airNear += 1   # a fresh press swung at the air with a body within 2 bh (reported: the stand-in's change 1 waits on Game Design)
			if hold:
				_holdTally(S, s, t, ins[s], w, has, mk, hticks, r, hs[s])
			var cs: Array = []
			for e in S.out.fx:
				if e.type == "cue" and int(e.actor) == s and String(e.kind) == "horde_target":
					var k: int = -1
					var ks: String = String(e.source).split("|")[0]   # (source: keys|had|own)
					for q in range(SimHorde.seats, S.fighters.size()):
						if ks != "" and String(S.fighters[q].keys) == ks:
							k = q
					cs.append([String(e.text), k])
			var moved: bool = has != w[1] or (has and mk != w[2])
			if moved and cs.is_empty() and has and w[1] and _carried(S, int(w[2]), mk):
				continue   # the same enemy, carried into a flight slot as it broke: not a change of target
			if not moved and cs.is_empty():
				continue
			var i: SimIntent = ins[s]
			var late: bool = w[14] and not DirFinish.holding(A)   # a press made in a finish's stop acts on the tick the stop ends, as if made then (rulings-2026-12-20 section 2a)
			var pressed: bool = i.light or i.heavy or i.sig or i.rsStart or _released(S, s) or late   # (a held B or stick strike is pressed at its release: section 5's charge)
			var pointed: bool = pressed and (i.rsStart or Vector2(i.mx, i.my).length() > 0.5 or _released(S, s) or (late and int(w[15]) > 0))   # (a held stick strike points with its press's direction at its release)
			var bad: String = "silent" if cs.is_empty() else ""
			var curHas: bool = w[1]
			var cur: int = w[2]
			for c in cs:
				var why: String = c[0]
				var fine: bool = false
				var tally: String = why
				if why == "point":
					fine = pointed or (w[3] != 0 and w[5] > 0 and c[1] == w[5] - 1)   # a press with a stick, or a kept flick's body as its blow starts
				elif why == "press":
					fine = pressed and (not curHas or _between(S, cur) or (c[1] >= 0 and ((DirBands.dist(A, S.fighters[cur]) > DirHorde.lungeReach(S) and DirBands.dist(A, S.fighters[c[1]]) <= trade)
							or (_preDist(S, pre, s, cur) > DirHorde.lungeReach(S) and _preDist(S, pre, s, c[1]) <= trade))))   # read where they stood when the press chose, or after the tick's moves (2026-12-15: a target 1,381 out came 118 nearer inside the tick, past the reach before it and inside after)
					tally = "press" if not curHas else "pressFar"   # from nobody (steps 3 and 4), or the enemy on you with the target past reach
					if not fine and hold and int(hs[s].pressT) >= 0 and t - int(hs[s].pressT) >= hticks and c[1] >= 0 and DirBands.dist(A, S.fighters[c[1]]) <= trade + 1.0e-6:
						fine = true   # the hold's due tick with an enemy on him: the hold's one blow takes them
						tally = "onYou"
				elif why == "fall":
					var stepB: bool = (w[3] != 0 or pressed) and w[4] > 0 and _outOf(S, w[4] - 1)   # a kept press whose blow's body fell: its 1.5 bh step (from nobody, or from a target the fall's rule handed over); the press may be this tick's, kept and thrown as the blow lands
					fine = (curHas and _outOf(S, cur)) or stepB
					if not (curHas and _outOf(S, cur)):
						tally = "kept"   # the step alone explains it: the new target within stringStepBh, or nobody
						fine = stepB and (c[1] < 0 or DirBands.dist(A, S.fighters[c[1]]) <= step + 1.0e-6)
				elif why == "leash":
					var gap: float = _gapAtLeash(S, A, S.fighters[cur], hold and int(w[8]) != 1)
					fine = curHas and gap > lsh and (not hold or cur != w[2] or gap > float(w[9]) - 1.0)   # (with the hold on, only while the gap grows)
				elif why == "hold":
					fine = hold and not curHas and c[1] >= 0 and int(hs[s].pressT) >= 0 and t - int(hs[s].pressT) >= hticks and (c[1] == w[2] or _outOf(S, w[2]) or _pastLeashBroken(S, s, w[2], int(w[8]) != 1))   # the hold's take: whom the fighter faced, after its ticks held
				if not fine:
					bad = why
					break
				r[tally] += 1
				curHas = c[1] >= 0
				if c[1] >= 0:
					cur = c[1]
			if bad == "" and (curHas != has or (has and cur != mk)):
				bad = "end"   # the cues don't account for where the target stands
			if bad != "":
				r.unexplained += 1
				if bad == "silent":
					r.silent += 1
				if r.first == "":
					r.first = "t %d seat %d (%s): %s p%d -> %s p%d, cues %s (pressed %s, stick %.2f %.2f); the one before: %s" % [t, s, bad, str(w[1]), w[2], str(has), mk, str(cs), str(pressed), i.mx, i.my, w[16]]
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	_tOn(false)
	_hOn(false)
	DirHorde.holdBlind = false
	return r


## Hold to go over a seeded run, one seat's tick (T16): the flights started (none with a body within tradeBh); the chase ticks, each with the
## attack held, after the flier's own target (one that falls later in the same tick, after the step, still counts: the hold ends on the next),
## toward it and never faster than flat out (from a flight's second tick: its first follows the
## player's own flight of that tick); no chase tick after a hit landed in a hold until the button is let go or pressed again; no blow after an
## arrival's while the button stays held with no new press; each fresh swing at the air (the latest press) still held hold.ticks later, with
## nothing that ends a hold (a release, a dodge, a guard, escape, a hit, the fighter not free, a blow of their own, a change of target) and a
## body in the fight, flying or striking by then. st: the seat's state.
func _holdTally(S: SimState, s: int, t: int, i: SimIntent, w: Array, has: bool, mk: int, hticks: int, r: Dictionary, st: Dictionary) -> void:
	var A = S.fighters[s]
	var held: bool = i.lightHeld or i.heavyHeld or i.sigHeld
	var pressed: bool = i.light or i.heavy or i.sig or i.rsStart
	var go: bool = DirHorde._tg(A, DirHorde.T_GO) == 1
	var hitNow: bool = A.hd.taken > int(w[12])
	var air: bool = false
	var starts: int = 0
	var arrived: bool = false
	for e in S.out.fx:
		if e.type != "cue" or int(e.actor) != s:
			continue
		if String(e.kind) == "horde_blow" and String(e.text) == "air" and String(e.source) == "":
			air = true
		elif String(e.kind) == "horde_blow" and String(e.text) == "start":
			starts += 1
		elif String(e.kind) == "horde_hold" and String(e.text) == "stop":
			r.stops[String(e.source)] = int(r.stops.get(String(e.source), 0)) + 1
			arrived = arrived or String(e.source) == "arrived"
	if not held:
		st.pressT = -1
	elif air:
		st.pressT = t
	if go:
		r.chaseTicks += 1
		if not held:
			r.chaseNoHold += 1
		var ht: int = DirHorde._tg(A, DirHorde.T_HT) - 1
		if not has or mk != ht:
			var fellLate: bool = false   # its target fell later in the tick, after the flight's step went after it (to the partner, a shot): the hold ends "fell" on the next tick
			for e in S.out.fx:
				if e.type == "cue" and int(e.actor) == s and String(e.kind) == "horde_target" and String(e.text) == "fall":
					fellLate = true
			if fellLate:
				r.fellLate += 1
			else:
				r.notOwn += 1
		if int(w[8]) == 1:
			var dx: float = SimWrap.sdx(float(w[6]), A.x)
			var dy: float = A.y - float(w[7])
			var most: float = SimShots.flatOut(S, A) * float(DirInterrupt.data().target.hold.speedMul) * S.dt + 1.0e-6
			var fl: float = SimFighter.floorFor(S, A, A.x, A.z if S.depthOn else 0.0)
			var stood: bool = absf(A.y - fl) <= 1.0e-6 and dy > 0.0   # the ground under the end of the step is what holds the flier up there, as in any flight: its climb isn't flown, so only the way across counts
			if SimDetMath.hypot(dx, dy) > 0.5 * most and not stood:
				r.overHalf += 1
			if SimDetMath.hypot(dx, dy) > most:
				var lifted: bool = stood and absf(dx) <= most
				if lifted:
					r.byGround += 1
				else:
					r.tooFast += 1
				print("  T16 read: " + ("lifted by the ground" if lifted else "too fast") + ", the floor there %.3f, now at %.3f" % [fl, A.y] + ", t %d seat %d: %.1f across and %.1f up in a tick, flat out %.1f; from %.0f, %.0f, a house there before %s, now %s, state %s, a rush %s, the swing on %s" % [t, s, dx, dy, SimShots.flatOut(S, A) * S.dt, float(w[6]), float(w[7]),
					str(DirWalls.inside(S, float(w[6]), float(w[7]), A.z) != null), str(DirWalls.inside(S, A.x, A.y, A.z) != null), A.state, str(A.rush != null), str(S.swing != null and S.swing.active)])
			if int(w[2]) == ht and dx * SimWrap.sdx(float(w[6]), float(w[10])) + dy * (float(w[11]) - float(w[7])) < 0.0:
				r.wrongWay += 1
		else:
			r.flights += 1
			for k in range(SimHorde.seats, S.fighters.size()):
				if not _outOf(S, k) and DirBands.dist(A, S.fighters[k]) <= float(DirInterrupt.data().target.tradeBh) * BHU:
					r.startNear += 1   # a flight started with an enemy on him
					break
	if hitNow and held and int(w[13]) != 0:
		st.lock = true
		r.holdHits += 1
	elif not held or pressed:
		st.lock = false
	if st.lock and go:
		r.lockTicks += 1
	if arrived and held:
		st.spent = true
		r.arrivals += 1
	elif st.spent:
		if not held or pressed:
			st.spent = false
		elif starts > 0:
			r.secondBlows += 1
	if air and held:
		st.airT = t
		st.spoilt = false
		st.tgtAt = mk if has else -1
		return
	if int(st.airT) < 0:
		return
	if t == int(st.airT) + hticks:
		if not st.spoilt and not hitNow and held and not (i.dodge or i.guard or i.guardPress) and A.state == "free" and A.stunTicks <= 0 and _near(S, s) != null:
			r.holdsDue += 1
			if not (go or A.hd.at != 0):
				r.nowhere += 1
				if r.firstHold == "":
					r.firstHold = "t %d seat %d: held since t %d, no flight (target %s p%d)" % [t, s, int(st.airT), str(has), mk]
		st.airT = -1
		return
	if not held or pressed or hitNow or i.dodge or i.guard or i.guardPress or A.state != "free" or A.stunTicks > 0 or A.hd.at != 0 or (mk if has else -1) != int(st.tgtAt):
		st.spoilt = true
	if not held:
		st.airT = -1


func _outOf(S: SimState, k: int) -> bool:
	return S.fighters[k].out or S.fighters[k].hd.phase == 6 or DirHorde._downward(S.fighters[k])   # (the juggle: a slammed body is on its way down)


## DirBands.dist between fighters i and j where they stood before the step (pre: [x, y, z] each).
func _preDist(S: SimState, pre: Array, i: int, j: int) -> float:
	var a: Array = pre[i]
	var b: Array = pre[j]
	if float(a[2]) != float(b[2]) and (S.fighters[i].zT != 0.0 or S.fighters[j].zT != 0.0):
		return SimDetMath.hypot(SimDetMath.hypot(SimWrap.sdx(float(a[0]), float(b[0])), float(b[1]) - float(a[1])), float(b[2]) - float(a[2]))
	return SimDetMath.hypot(SimWrap.sdx(float(a[0]), float(b[0])), float(b[1]) - float(a[1]))


func _changesOff(seed: int, two: bool, ticks: int, wave: int) -> Dictionary:
	var on: bool = false
	_tOn(on)
	var r := {"point": 0, "fall": 0, "leash": 0, "escape": 0, "press": 0, "kept": 0, "unexplained": 0, "silent": 0, "airNear": 0, "pressFar": 0, "first": ""}
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	S.horde.wave = wave - 1   # (the check's: the run opens on wave `wave`, its tough bodies and quick ones among the fodder)
	var lsh: float = float(DirInterrupt.data().target.leashBh) * BHU
	for t in range(ticks):
		var ins: Array = [_roamer(S, 0, t), _roamer(S, 1, t + 37) if two else null, null, null, null]
		var was: Array = []
		for s in range(2):
			var A = S.fighters[s]
			was.append([A.out, DirHorde.hasTarget(A) if on else true, int(S.horde.mark[s]), A.hd.buf, DirHorde._tg(A, DirHorde.T_BLOW), A.hd.at])
		for s in range(2):
			S.fighters[s].hp = S.fighters[s].maxhp
		SimCore.step(S, ins)
		for s in range(2):
			var A = S.fighters[s]
			var w: Array = was[s]
			if w[0] or A.out or S.horde.over != 0:
				continue
			var has: bool = DirHorde.hasTarget(A) if on else true
			var mk: int = int(S.horde.mark[s])
			if has == w[1] and (not has or mk == w[2]):
				continue
			if has and w[1] and _carried(S, int(w[2]), mk):
				continue   # the same enemy, carried into a flight slot as it broke
			var i: SimIntent = ins[s]
			var pressed: bool = i.light or i.heavy or i.sig or i.rsStart or _released(S, s)   # (a held B or stick strike is pressed at its release: section 5's charge)
			var pointed: bool = pressed and (i.rsStart or Vector2(i.mx, i.my).length() > 0.5 or _released(S, s))   # (a held stick strike points with its press's direction at its release)
			var cue: bool = false
			for e in S.out.fx:
				if e.type == "cue" and int(e.actor) == s and String(e.kind) == "horde_target":
					cue = true
			if not cue:
				r.silent += 1
			var why: String = ""
			if not w[1]:
				why = "press" if pressed else ("kept" if w[3] != 0 and w[4] > 0 and S.fighters[w[4] - 1].out or w[3] != 0 and w[4] > 0 and S.fighters[w[4] - 1].hd.phase == 6 else "")
			elif S.fighters[w[2]].out or S.fighters[w[2]].hd.phase == 6:
				why = "fall"
			elif not has and DirBands.dist(A, S.fighters[w[2]]) > lsh:
				why = "leash"
			elif pointed and has:
				why = "point"
			if why == "":
				r.unexplained += 1
				if r.first == "":
					r.first = "t %d seat %d: %s p%d -> %s p%d (pressed %s, stick %.2f %.2f)" % [t, s, str(w[1]), w[2], str(has), mk, str(pressed), i.mx, i.my]
			else:
				r[why] += 1
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	_tOn(false)
	return r


## T14: seeded runs (alone and with two): 0 target changes from any cause besides pointing, a fall, the leash, escape, or a press that takes a
## target (from nobody by steps 3 and 4, or the enemy on you by Game Design's 2026-12-09 ruling), every change said; 0 fresh swings at the air
## with a body within 2 bh. The
## switch off, today's pick at every press, is the control. With -- mash, the mash re-read (reported, as the Pile-On page's mash row is).
func _t14() -> void:
	print("-- T14: the kept target over seeded runs")
	var on: Dictionary = {"unexplained": 0, "silent": 0, "point": 0, "fall": 0, "leash": 0, "escape": 0, "press": 0, "pressFar": 0, "kept": 0, "airNear": 0, "first": ""}
	var off: Dictionary = on.duplicate()
	for c in [[5, false, 1], [6, false, 5], [7, true, 5], [8, false, 8]]:
		var a: Dictionary = _changes(c[0], c[1], 5000, true, c[2])
		var b: Dictionary = _changes(c[0], c[1], 5000, false, c[2])
		print("  seed %d%s, wave %d, on %s" % [c[0], " (two)" if c[1] else "", c[2], str(a)])
		print("  seed %d%s, wave %d, off %s" % [c[0], " (two)" if c[1] else "", c[2], str(b)])
		for k in on.keys():
			if k != "first":
				on[k] += int(a[k])
				off[k] += int(b[k])
		if on.first == "":
			on.first = a.first
		if off.first == "":
			off.first = b.first
	ok(on.unexplained == 0 and on.silent == 0 and on.point + on.fall > 0, "T14: 0 target changes from any other cause than pointing, a fall, the leash, escape, or a press that takes a target, and none unsaid, over 4 runs (pointed %d, fell %d, leash %d, escape %d; a press took one from nobody %d, the enemy on you with the target past reach %d; a kept press after a fall %d) %s" % [on.point, on.fall, on.leash, on.escape, on.press, on.pressFar, on.kept, on.first])
	ok(on.airNear == 0, "T14: 0 fresh presses swing at the air with a body within 2 bh, the enemy on you coming first (on %d; off, the control's count, %d)" % [on.airNear, off.airNear])
	ok(off.unexplained > 0, "T14: the control: the switch off (a pick at every press) changes target with nothing to explain it %d times (first: %s)" % [off.unexplained, off.first])
	DirHorde.turnsForTests = true
	var turned: Dictionary = _changes(7, true, 5000, true, 5)
	DirHorde.turnsForTests = false
	print("      seed 7 with the turn of before 28 December: %d said nothing (first: %s)" % [turned.silent, turned.first])   # (printed: it needs the juggle and the smashes on in the data)
	if OS.get_cmdline_user_args().has("mash"):
		_t14mash()   # (reported, not gated: run by hand with -- mash, as it is a long read)


## The masher: flies at the nearest body with the stick toward it, and mashes X eight times a second; nothing else.
func _masher(S: SimState, s: int, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[s]
	var M = _near(S, s)
	if M != null and DirBands.dist(a, M) > 2.0 * BHU:
		i.mx = 1.0 if SimWrap.sdx(a.x, M.x) > 0.0 else -1.0
		i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = DirBands.dist(a, M) > 20.0 * BHU
	i.light = t % 7 == 0
	return i


## The mash re-read (the spec section 8; reported, not gated; only with -- mash): a pad that only mashes X, alone, two seeds, 4 minutes each from wave 1 and from
## wave 5 (tough and quick bodies among the fodder), the switch off and on: bodies felled, body lost, swings at the air, blows started.
func _t14mash() -> void:
	for c in [[false, 1], [true, 1], [false, 5], [true, 5]]:
		var on: bool = c[0]
		_tOn(on)
		var tot := {"felled": 0, "lost": 0.0, "air": 0, "airKept": 0, "airNear": 0, "airFreshNear": 0, "start": 0, "waves": 0}
		for sd in [5, 6]:
			var S := _horde(sd, false, PLAYS)
			S.horde.wave = c[1] - 1
			var hp0: float = S.fighters[0].hp
			for t in range(14400):
				SimCore.step(S, [_masher(S, 0, t), null, null, null, null])
				for q in _cues(S.out.fx, "horde_blow"):
					if q[0] == "air":
						tot.air += 1
						if q[1] == "kept":
							tot.airKept += 1   # a kept press dropped (its body fell and none was within 1.5 bh)
						var M = _near(S, 0)
						if M != null and DirBands.dist(S.fighters[0], M) <= 2.0 * BHU:
							tot.airNear += 1   # a swing at the air with a body at arm's length (the target kept past the reach, or the kept press dropped)
							if q[1] == "":
								tot.airFreshNear += 1   # ... a fresh press's (Game Design's 2026-12-09 ruling: the enemy on you comes first)
					elif q[0] == "start":
						tot.start += 1
				S.out.fx.clear()
				S.out.feed.clear()
				if S.horde.over != 0:
					break
			tot.felled += S.horde.felled
			tot.lost += (hp0 - S.fighters[0].hp) / S.fighters[0].maxhp
			tot.waves += S.horde.wave
			SimCore.dispose(S)
		print("  mash re-read from wave %d, switch %s: felled %d, body lost %.0f%% a run, swings at the air %d (%d of them kept presses dropped; %d with a body at arm's length, %d of those fresh presses), blows %d, waves reached %d (two runs, 4 min each)" % [c[1], "on" if on else "off", tot.felled, 50.0 * tot.lost, tot.air, tot.airKept, tot.airNear, tot.airFreshNear, tot.start, tot.waves])
	_tOn(false)
	ok(true, "T14: the mash re-read is reported above (not gated)")


## T15: the switch off writes no target state: in a horde run no seat's integers reach the target's block; on, a press sizes exactly it. The
## target's block sits past every other: a long one-on-one in the build Orb plays never sizes a fighter's integers past its start.
func _t15() -> void:
	print("-- T15: the target's integers")
	var b: int = DirHorde._tb()
	_tOn(false)
	_showOff(true)
	WorldBrunt.setRoof(false)   # (the roof send and the flurry keep their own integers past the target's: with one on, the block is written for it)
	SimHorde.data().blow.flurry.enabled = false
	var S := _horde(5, true, PLAYS)
	var most: int = 0
	for t in range(3000):
		SimCore.step(S, [_roamer(S, 0, t), _roamer(S, 1, t + 37), null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		for s in range(2):
			most = maxi(most, S.fighters[s].act.dirI.size())
	SimCore.dispose(S)
	WorldBrunt.setRoof(own.roof)
	ok(most <= b, "T15: switch off, a horde run with two never sizes a seat's integers to the target's block (most %d, the block at %d)" % [most, b])
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var V := SimCore.createSim()
	SimCore.newMatch(V, 5, {"p1": true, "p2": true}, su)
	var duel: bool = not V.hordeOn and V.fighters.size() == 2
	var big: int = 0
	for _t in range(6000):
		SimCore.step(V, [null, null])
		V.out.fx.clear()
		V.out.feed.clear()
		for f in V.fighters:
			big = maxi(big, f.act.dirI.size())
	SimCore.dispose(V)
	ok(duel and big <= b, "T15: a one-on-one (the computer both sides, 100 s, the build Orb plays) never reaches the target's block (most %d, the block at %d)" % [big, b])
	_tOn(true)
	_hOn(false)
	var sz: Array = []
	var has: bool = true
	for c in [[false, false], [true, false], [false, true]]:
		WorldBrunt.setRoof(c[0])
		SimHorde.data().blow.flurry.enabled = c[1]
		var T := _stage([[1.0, 0.0, 1]], 1.0)
		_press(T, _x())
		sz.append(T.fighters[0].act.dirI.size() - b)
		has = has and DirHorde.hasTarget(T.fighters[0])
		SimCore.dispose(T)
	_showOff(false)
	ok(sz == [DirHorde.T_N, DirHorde.T_RN, DirHorde.P_N] and has, "T15: on, a press sizes the seat's integers to the target's block (%d past its start; %d with the roof send on, %d with the flurry on, whose integers follow it)" % sz)
	_own()


## One staged tick with seat 0's intent i: how far seat 0 moved, whether it flies (T_GO), its target, its blow, this tick's cues and HOLD feed.
func _hstep(S: SimState, i: SimIntent) -> Dictionary:
	var A = S.fighters[0]
	A.hp = A.maxhp
	var x0: float = A.x
	var y0: float = A.y
	SimCore.step(S, [i, null, null, null, null])
	var feed: Array = []
	for l in S.out.feed:
		if String(l.tag).ends_with("HOLDS TO GO") or String(l.tag).ends_with("HOLD ENDS"):
			feed.append(String(l.tag) + ": " + String(l.sub))
	var r := {"d": SimDetMath.hypot(SimWrap.sdx(x0, A.x), A.y - y0), "dx": SimWrap.sdx(x0, A.x), "go": DirHorde._tg(A, DirHorde.T_GO), "hold": DirHorde._tg(A, DirHorde.T_HOLD), "cap": _cap(S),
			"has": DirHorde.hasTarget(A), "mark": int(S.horde.mark[0]), "at": A.hd.at, "w": A.hd.w, "cues": _cues(S.out.fx, "horde_target"), "blow": _cues(S.out.fx, "horde_blow"),
			"hc": _cues(S.out.fx, "horde_hold"), "feed": feed}
	S.out.fx.clear()
	S.out.feed.clear()
	return r


## X pressed (with the stick at mx) and held n ticks in all, then `rest` ticks of nothing; `last` replaces the first let-go tick's pad when given.
## `mid` is called before tick `at` (a test's own move). One record a tick (_hstep).
func _hrun(S: SimState, n: int, rest: int, mx: float = 0.0, last: SimIntent = null, at: int = -1, mid: Callable = Callable()) -> Array:
	var out: Array = []
	for t in range(n + rest):
		if t == at and mid.is_valid():
			mid.call(S)
		var i := SimIntent.new()
		if t < n:
			i.light = t == 0
			i.lightHeld = true
			i.mx = mx
		elif t == n and last != null:
			i = last
		out.append(_hstep(S, i))
	return out


## The flight's step a tick at flat out (hold.speedMul of it).
func _cap(S: SimState) -> float:
	return SimShots.flatOut(S, S.fighters[0]) * float(DirInterrupt.data().target.hold.speedMul) * SimConst.DT


## The first tick from `from` on that a record says it flies (go 1), or -1.
func _firstGo(rec: Array, from: int = 0) -> int:
	for t in range(from, rec.size()):
		if int(rec[t].go) == 1:
			return t
	return -1


## The ticks of a run whose record moved (more than a thousandth of a unit).
func _moved(rec: Array, a: int, b: int) -> int:
	var n: int = 0
	for t in range(a, mini(b, rec.size())):
		if float(rec[t].d) > 1.0e-3:
			n += 1
	return n


func _t16() -> void:
	print("-- T16: hold to go")
	var hticks: int = int(DirInterrupt.data().target.hold.ticks)
	_t16wait(hticks)
	_t16stop(hticks)
	_t16own()
	_t16take(hticks)
	_t16cone()
	_t16reach(hticks)
	_t16fall()
	_t16pressed()
	_t16leash()
	_t16ease(hticks)
	_t16hit(hticks)
	_t16onyou(hticks)
	_t16once()
	_t16partner(hticks)
	_t16pass()
	_t16faced(hticks)
	_t16mash()
	_t16runs()
	_npOff(true)   # (the state rows measure the target's and the hold's blocks, written before NP's slots)
	_t16state()
	_npOff(false)


## The six conditions' first three: the kept target 25 bh off, X held. It swings at the air on its tick, stands for hold.ticks (the tap's
## swing), flies on the next at flat out, straight at its target, and the lunge with its wind-up takes over in reach. Each flight told in the
## feed. The control: the hold off, it never flies.
func _t16wait(hticks: int) -> void:
	var res: Array = []
	for on in [true, false]:
		_tOn(true)
		_hOn(on)
		var S := _stage([[25.0, 0.0, 2]], 1.0)
		_aim(S, 2)
		var cap: float = _cap(S)
		res.append([_hrun(S, 34, 0), cap, DirHorde.lungeReach(S)])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	var rec: Array = res[0][0]
	var cap: float = res[0][1]
	var g: int = _firstGo(rec)
	ok(rec[0].blow.size() == 1 and rec[0].blow[0][0] == "air" and _moved(rec, 0, hticks) == 0 and g == hticks,
			"T16 wait: the target 25 bh off, X held: a swing at the air on its tick, still for %d ticks, flying from the next (moved %d of the first %d; flies from tick %d)" % [hticks, _moved(rec, 0, hticks), hticks, g])
	var speedOk: bool = g >= 0
	var toward: bool = g >= 0
	var last: int = g
	var lo: float = INF
	var hi: float = 0.0
	for t in range(maxi(g, 0), rec.size()):
		if int(rec[t].go) != 1:
			break
		last = t
		lo = minf(lo, float(rec[t].d))
		hi = maxf(hi, float(rec[t].d))
		var want: float = float(rec[t].cap) * minf(1.0, float(t - g + 1) / float(maxi(1, int(DirInterrupt.data().target.hold.easeTicks))))   # easing in, then the tick's flat out (it grows with the fighter's power)
		speedOk = speedOk and float(rec[t].d) <= want + 1.0e-6 and float(rec[t].d) >= 0.999 * want
		toward = toward and float(rec[t].dx) > 0.0
	ok(speedOk and toward, "T16 wait: the flight eases in over hold.easeTicks (%d) to the tick's flat out (%.3f units at the start, hold.speedMul %.2f), straight at the target (ticks %d to %d; steps %.3f to %.3f)" % [int(DirInterrupt.data().target.hold.easeTicks), cap, float(DirInterrupt.data().target.hold.speedMul), g, last, lo, hi])
	var lunge: int = -1
	for t in range(rec.size()):
		if int(rec[t].at) != 0 and lunge < 0:
			lunge = t
	var told: bool = lunge >= 0 and rec[lunge].blow.size() >= 1 and rec[lunge].blow[0][0] == "start" and rec[lunge].feed.size() == 1 and String(rec[lunge].feed[0]).contains("takes over") \
			and rec[g].feed.size() == 1 and String(rec[g].feed[0]).contains("HOLDS TO GO") and String(rec[g].feed[0]).contains("his target") \
			and rec[g].hc == [["go", "target"]] and rec[lunge].hc == [["stop", "arrived"]]
	ok(lunge == last + 1 and int(rec[lunge].go) != 1 and told, "T16 wait: in reach the lunge takes over on that tick, wind-up and all, and the feed tells the flight's start and its end (%s | %s)" % [str(rec[g].feed) if g >= 0 else "", str(rec[lunge].feed) if lunge >= 0 else ""])
	var off: Array = res[1][0]
	ok(_moved(off, 0, off.size()) == 0 and _firstGo(off) < 0, "T16 wait, the control: the hold off, X held 34 ticks never flies (moved %d ticks)" % _moved(off, 0, off.size()))


## Letting go, a dodge, a guard: each ends the flight on its own tick, with no step that tick. The control: letting go with the release blind
## (tests only) flies on.
func _t16stop(hticks: int) -> void:
	var cases: Array = [["let go", null, false, "letgo"], ["a dodge", "dodge", false, "dodge"], ["a guard", "guard", false, "guard"], ["let go", null, true, ""]]
	var out: Array = []
	for c in cases:
		_tOn(true)
		_hOn(true)
		DirHorde.holdBlind = c[2]
		var S := _stage([[28.0, 0.0, 2]], 1.0)
		_aim(S, 2)
		var lastI := SimIntent.new()
		if c[1] == "dodge":
			lastI.lightHeld = true
			lastI.dodge = true
		elif c[1] == "guard":
			lastI.lightHeld = true
			lastI.guard = true
			lastI.guardPress = true
		var rec: Array = _hrun(S, hticks + 3, 5, 0.0, lastI)
		out.append([rec, _cap(S)])
		SimCore.dispose(S)
	DirHorde.holdBlind = false
	_hOn(false)
	_tOn(false)
	var n: int = hticks + 3
	for j in range(3):
		var rec: Array = out[j][0]
		var cap: float = out[j][1]
		var noGo: bool = true
		for t in range(n, rec.size()):
			noGo = noGo and int(rec[t].go) != 1
		var still: bool = float(rec[n].d) <= 1.0e-6 and _moved(rec, n + 1, rec.size()) == 0 if j == 0 else float(rec[n].d) < 0.5 * cap   # (a dodge moves him by itself)
		ok(int(rec[n - 1].go) == 1 and noGo and still and rec[n].feed.size() == 1 and String(rec[n].feed[0]).contains(cases[j][0]) and rec[n].hc == [["stop", cases[j][3]]],
				"T16 stop: %s ends the flight on its own tick, with no step of it that tick (moved %.4f) nor after; said %s, told (%s)" % [cases[j][0], float(rec[n].d), str(rec[n].hc), str(rec[n].feed)])
	var blind: Array = out[3][0]
	ok(int(blind[n].go) == 1 and float(blind[n].d) > 0.5 * float(out[3][1]), "T16 stop, the control: with the release blind (tests only) it flies on after letting go (flies %d, moved %.2f)" % [int(blind[n].go), float(blind[n].d)])


## It flies after the player's own target only: the target 25 bh right, a body 20 bh behind, nearer; every step goes right, the target nearer
## and the other farther each tick. The control: the hold off, nothing moves.
func _t16own() -> void:
	var res: Array = []
	for on in [true, false]:
		_tOn(true)
		_hOn(on)
		var S := _stage([[25.0, 0.0, 2], [-20.0, 0.0, 1]], 1.0)
		_aim(S, 2)
		var A = S.fighters[0]
		var d2: Array = []
		var d3: Array = []
		var rec: Array = []
		for t in range(18):
			var i := SimIntent.new()
			i.light = t == 0
			i.lightHeld = true
			rec.append(_hstep(S, i))
			d2.append(DirBands.dist(A, S.fighters[2]))
			d3.append(DirBands.dist(A, S.fighters[3]))
		res.append([rec, d2, d3])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	var rec: Array = res[0][0]
	var g: int = _firstGo(rec)
	var fine: bool = g >= 0
	for t in range(maxi(g, 1), rec.size()):
		if int(rec[t].go) == 1:
			fine = fine and float(rec[t].dx) > 0.0 and res[0][1][t] < res[0][1][t - 1] and res[0][2][t] > res[0][2][t - 1] and int(rec[t].mark) == 2
	ok(fine, "T16 own: the target 25 bh right, a nearer body 20 bh behind: the flight goes after the target only (flies from tick %d)" % g)
	ok(_moved(res[1][0], 0, 18) == 0, "T16 own, the control: the hold off, nothing flies")


## With no target, the press swings and turns the fighter to the nearest body (22 bh behind, the other 26 bh in front); after hold.ticks held the
## hold takes that body as the target, said (horde_target "hold", keys|0|0), and flies at it. The controls: a tap, a hold one tick short, and the
## hold off never take a target.
func _t16take(hticks: int) -> void:
	var bodies: Array = [[-22.0, 0.0, 1], [26.0, 0.0, 1]]
	_tOn(true)
	_hOn(true)
	var S := _stage(bodies, 1.0)
	_aim(S, -1, 3)
	var keys: String = String(S.fighters[2].keys)
	var rec: Array = _hrun(S, 16, 0)
	SimCore.dispose(S)
	var before: bool = true
	for t in range(hticks):
		before = before and not rec[t].has and rec[t].cues.is_empty()
	var at: Dictionary = rec[hticks]
	ok(int(rec[0].mark) == 2 and before and at.has and int(at.mark) == 2 and at.cues.size() == 1 and at.cues[0][0] == "hold" and at.cues[0][1] == keys + "|0|0" and int(at.go) == 1 and float(at.dx) < 0.0 \
			and at.feed.size() == 1 and String(at.feed[0]).contains("taken as his target") and at.hc == [["go", "take"]],
			"T16 take: nobody, X held: the press turns him to the nearest (p%d), no target for %d ticks, then that body is taken, said %s, and flown at (%s)" % [int(rec[0].mark), hticks, str(at.cues), str(at.feed)])
	var ctl: Array = []
	for c in [[1, true], [hticks, true], [16, false]]:
		_hOn(c[1])
		var T := _stage(bodies, 1.0)
		_aim(T, -1, 3)
		var r2: Array = _hrun(T, c[0], 20 - c[0])
		var took: bool = false
		for x in r2:
			took = took or x.has or not x.cues.is_empty()
		ctl.append(took)
		SimCore.dispose(T)
	_hOn(false)
	_tOn(false)
	ok(not ctl[0] and not ctl[1] and not ctl[2], "T16 take, the controls: a tap, a hold of %d ticks let go, and the hold off never take a target (took %s)" % [hticks, str(ctl)])


## The far cone (Game Design, 2026-12-09): with nobody and the stick pushed at a body 26 bh in front (past the lunge, inside the leash), the
## press turns him to it, not to the nearer one behind, and the hold takes it and flies right. Past the leash (34 bh) the cone is empty: the
## nearest. The control: the hold off, the turn goes to the nearest, as before.
func _t16cone() -> void:
	var r: Array = []
	for c in [[26.0, true], [26.0, false], [34.0, true]]:
		_tOn(true)
		_hOn(c[1])
		var S := _stage([[-22.0, 0.0, 1], [float(c[0]), 0.0, 1]], 1.0)
		_aim(S, -1, 2)
		var rec: Array = _hrun(S, 14, 0, 1.0)
		var g: int = _firstGo(rec)
		r.append([int(rec[0].mark), g, (float(rec[g].dx) if g >= 0 else 0.0), rec[13].has, int(rec[13].mark)])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	ok(r[0][0] == 3 and r[0][1] >= 0 and r[0][2] > 0.0 and r[0][3] and r[0][4] == 3, "T16 cone: nobody, the stick right at a body 26 bh in front: the turn goes to it, the hold takes it and flies right (turned to p%d, flies from %d)" % [r[0][0], r[0][1]])
	ok(r[1][0] == 2 and r[2][0] == 2, "T16 cone, the controls: the hold off, the turn goes to the nearest (p%d); a body past the leash (34 bh) isn't in the cone (p%d)" % [r[1][0], r[2][0]])


## In reach at the take: nobody, the only body 12 bh behind (in the lunge's reach, but behind and past 8 bh, so the press found nobody): after
## hold.ticks the hold takes it and the lunge takes over at once, with no flight.
func _t16reach(hticks: int) -> void:
	_tOn(true)
	_hOn(true)
	var S := _stage([[-12.0, 0.0, 1]], 1.0)
	_aim(S, -1, 2)
	var rec: Array = _hrun(S, hticks + 4, 0)
	SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	var at: Dictionary = rec[hticks]
	ok(rec[0].blow.size() == 1 and rec[0].blow[0][0] == "air" and _firstGo(rec) < 0 and at.has and int(at.at) != 0 and at.blow.size() == 1 and at.blow[0][0] == "start" and at.cues.size() == 1 and at.cues[0][0] == "hold",
			"T16 reach: a body 12 bh behind: the press swings at the air; after %d ticks the hold takes it and the lunge starts at once, no flight (%s %s)" % [hticks, str(at.cues), str(at.blow)])


## The target falls mid-flight (the check's stand-in for a blow): he stops where he is, still holding, and the fall's rule's new target (a body
## 6 bh in front) is never flown at nor lunged at.
func _t16fall() -> void:
	_tOn(true)
	_hOn(true)
	var S := _stage([[25.0, 0.0, 2], [6.0, 0.0, 1]], 1.0)
	_aim(S, 2)
	var hticks: int = int(DirInterrupt.data().target.hold.ticks)
	var rec: Array = _hrun(S, hticks + 14, 0, 0.0, null, hticks + 3, func(T): DirHorde.fell(T, 2, 1))
	SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	var f: int = hticks + 3
	var still: bool = _moved(rec, f, rec.size()) == 0
	var never: bool = true
	for t in range(f, rec.size()):
		never = never and int(rec[t].go) != 1 and int(rec[t].at) == 0
	ok(int(rec[f - 1].go) == 1 and still and never and rec[f].feed.size() == 1 and String(rec[f].feed[0]).contains("he stops where he is") and rec[f].hc == [["stop", "fell"]],
			"T16 fall: the target falls mid-flight: he stops where he is, still holding, and never flies or lunges at the new target (p%d, has %s) (%s)" % [int(rec[f].mark), str(rec[f].has), str(rec[f].feed)])


## A press that hits someone is an ordinary held press: the target 25 bh off and a body 1.5 bh behind (step 2, the enemy on you); the target 5
## bh off (in reach). Neither ever counts a hold or flies.
func _t16pressed() -> void:
	var r: Array = []
	for b in [[[25.0, 0.0, 2], [-1.5, 0.0, 1]], [[5.0, 0.0, 2]]]:
		_tOn(true)
		_hOn(true)
		var S := _stage(b, 1.0)
		_aim(S, 2)
		var rec: Array = _hrun(S, 30, 0)
		var held: bool = false
		for x in rec:
			held = held or int(x.hold) != 0 or int(x.go) != 0
		r.append([rec[0].blow, held])
		SimCore.dispose(S)
	_tOn(true)
	_hOn(true)
	var R := _stage([[25.0, 0.0, 2]], 1.0)
	_aim(R, 2)
	var rs: Array = []
	for t in range(30):
		var i := SimIntent.new()
		i.rsStart = t == 0
		i.rsHeld = true
		i.rsDir = SimStrikeRead.RIGHT
		var x: Dictionary = _hstep(R, i)
		rs.append(int(x.hold) != 0 or int(x.go) != 0)
	SimCore.dispose(R)
	_hOn(false)
	_tOn(false)
	ok(not r[0][1] and r[0][0].size() >= 1 and r[0][0][0][0] == "start" and not r[1][1], "T16 pressed: a press that hits (the enemy on you; the target in reach), held 30 ticks, never counts a hold or flies (%s %s)" % [str(r[0][1]), str(r[1][1])])
	ok(not rs.has(true), "T16 pressed: a right-stick strike held 30 ticks never counts a hold (its hold is its charge)")


## The leash, with the hold on (Game Design, 2026-12-09): a target 35 bh off is kept while the gap holds, and dropped once the player opens it
## by a body height; nobody taken past the leash by the hold is kept while the flight closes the gap. The control: the hold off, the same target
## is dropped on the next tick, as before.
func _t16leash() -> void:
	var res: Array = []
	for on in [true, false]:
		_tOn(true)
		_hOn(on)
		var S := _stage([[35.0, 0.0, 2]], 1.0)
		_aim(S, 2)
		var keep: Array = []
		for t in range(6):
			keep.append(_hstep(S, SimIntent.new()).has)
		S.fighters[0].x = SimWrap.wrap(S.fighters[0].x - BHU)
		var x: Dictionary = _hstep(S, SimIntent.new())
		res.append([keep, x.has, x.cues])
		SimCore.dispose(S)
	_hOn(true)
	var T := _stage([[34.0, 0.0, 1]], 1.0)
	_aim(T, -1, 2)
	var rec: Array = _hrun(T, 24, 0)
	SimCore.dispose(T)
	_hOn(false)
	_tOn(false)
	var hticks: int = int(DirInterrupt.data().target.hold.ticks)
	var kept: bool = true
	for t in range(hticks, rec.size()):
		kept = kept and rec[t].has
	ok(not res[0][0].has(false) and not res[0][1] and res[0][2].size() == 1 and res[0][2][0][0] == "leash", "T16 leash: a target 35 bh off is kept while the gap holds (6 ticks), and dropped once he opens it, said %s" % str(res[0][2]))
	ok(kept and _firstGo(rec) == hticks, "T16 leash: the hold takes a body 34 bh off, past the leash, and keeps it while the flight closes the gap")
	ok(not res[1][0][0], "T16 leash, the control: the hold off, the target 35 bh off is dropped on the next tick, as before")


## The flight starts gently (the stand-in, 2026-12-09): X held and let go at hold.ticks + 1 and + 2 ticks has moved the player less than half a
## body height, the flight easing in over hold.easeTicks. The control: easeTicks 1 (no ease), let go at + 2, moves more.
func _t16ease(hticks: int) -> void:
	var res: Array = []
	var e0: int = int(DirInterrupt.data().target.hold.easeTicks)
	for c in [[hticks + 1, e0], [hticks + 2, e0], [hticks + 2, 1]]:
		_tOn(true)
		_hOn(true)
		DirInterrupt.data().target.hold.easeTicks = c[1]
		var S := _stage([[25.0, 0.0, 2]], 1.0)
		_aim(S, 2)
		var A = S.fighters[0]
		var x0: float = A.x
		var y0: float = A.y
		_hrun(S, c[0], 3)
		res.append(SimDetMath.hypot(SimWrap.sdx(x0, A.x), A.y - y0))
		SimCore.dispose(S)
	DirInterrupt.data().target.hold.easeTicks = e0
	_hOn(false)
	_tOn(false)
	ok(res[0] < 0.5 * BHU and res[1] < 0.5 * BHU, "T16 ease: X let go at %d and %d ticks has moved %.1f and %.1f units, under half a body height (%.1f), easing in over %d ticks" % [hticks + 1, hticks + 2, res[0], res[1], 0.5 * BHU, e0])
	ok(res[2] >= 0.5 * BHU, "T16 ease, the control: easeTicks 1 (no ease), let go at %d ticks, has moved %.1f units" % [hticks + 2, res[2]])


## A hit mid-flight (Game Design, 2026-12-09; hold.onHit "ends"): flying at a target 20 bh off, a body beside him lands its blow (the check's
## stand-in, DirHorde._strike), the button still held: no flight after it, said (stop, hit). Then he lets go a tick and presses X with the
## hitter 1.5 bh away: the hitter is hit, the cause press, and being hit never changed the target before that. The control: onHit "fliesOn"
## flies on after the hit.
func _t16hit(hticks: int) -> void:
	var rk: bool = bool(SimHorde.data().play.rear.enabled)
	SimHorde.data().play.rear["enabled"] = false   # (the hit comes from 1 bh behind, unwarned: with the rear third on, judged on arrival, it would miss; T29 is that rule's row)
	var res: Array = []
	for mode in ["ends", "fliesOn"]:
		_tOn(true)
		_hOn(true)
		DirInterrupt.data().target.hold.onHit = mode
		var S := _stage([[20.0, 0.0, 2], [-12.0, 0.0, 1]], 1.0)
		_aim(S, 2)
		var A = S.fighters[0]
		var H = S.fighters[3]
		var hk: String = String(H.keys)
		var rec: Array = _hrun(S, hticks + 2, 0)
		H.x = SimWrap.wrap(A.x - 1.0 * BHU)
		H.y = A.y
		var taken0: int = A.hd.taken
		DirHorde._strike(S, H)
		var landed: bool = A.hd.taken == taken0 + 1
		H.hd.phase = 5
		H.hd.t = S.tick + 100000
		var after: Array = []
		for t in range(8):
			var i := SimIntent.new()
			i.lightHeld = true
			after.append(_hstep(S, i))
		var kept: bool = DirHorde.hasTarget(A) and int(S.horde.mark[0]) == 2
		_hstep(S, SimIntent.new())
		H.x = SimWrap.wrap(A.x - 1.5 * BHU)
		H.y = A.y
		var pr: Dictionary = _hstep(S, _x())
		res.append([rec, after, pr, hk, landed, kept])
		SimCore.dispose(S)
	DirInterrupt.data().target.hold.onHit = "ends"
	_hOn(false)
	_tOn(false)
	SimHorde.data().play.rear["enabled"] = rk
	var r0: Array = res[0]
	var flew: bool = false
	for x in r0[1]:
		flew = flew or int(x.go) == 1
	var pressOk: bool = r0[2].cues == [["press", r0[3] + "|1|0"]] and r0[2].blow.size() >= 1 and r0[2].blow[0] == ["start", r0[3]]
	ok(int(r0[0][hticks + 1].go) == 1 and r0[4] and r0[1][0].hc == [["stop", "hit"]] and not flew and r0[5] and pressOk,
			"T16 hit: a hit lands mid-flight, the button held: said %s, no flight after it while held, the target kept; let go and X with the hitter 1.5 bh away: %s %s" % [str(r0[1][0].hc), str(r0[2].cues), str(r0[2].blow)])
	var on: bool = false
	for x in res[1][1]:
		on = on or int(x.go) == 1
	ok(res[1][4] and on, "T16 hit, the control: hold.onHit fliesOn flies on after the same hit")


## The flight starts only with nobody within tradeBh (the stand-in, 2026-12-09): X held at a target 25 bh off, a body brought to 1.5 bh behind
## during the count (by the check, at tick 5): at hold.ticks there is no flight, and the hold's one blow goes to that body, which becomes the
## target (said press). The control: the body left 20 bh behind, it flies.
func _t16onyou(hticks: int) -> void:
	var res: Array = []
	for near in [true, false]:
		_tOn(true)
		_hOn(true)
		var S := _stage([[25.0, 0.0, 2], [-20.0, 0.0, 1]], 1.0)
		_aim(S, 2)
		var k3: String = String(S.fighters[3].keys)
		var mid: Callable = func(T): T.fighters[3].x = SimWrap.wrap(T.fighters[0].x - 1.5 * BHU)
		var rec: Array = _hrun(S, hticks + 6, 0, 0.0, null, 5 if near else -1, mid)
		res.append([rec, k3])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	var rec: Array = res[0][0]
	var at: Dictionary = rec[hticks]
	ok(_firstGo(rec) < 0 and at.cues == [["press", res[0][1] + "|1|0"]] and at.blow.size() >= 1 and at.blow[0] == ["start", res[0][1]] and at.feed.size() == 1 and String(at.feed[0]).contains("HOLD ENDS: onyou"),
			"T16 on you: a body comes to 1.5 bh during the count: no flight; the hold's one blow takes it, said %s %s" % [str(at.cues), str(at.blow)])
	ok(_firstGo(res[1][0]) == hticks, "T16 on you, the control: the body 20 bh behind, it flies at tick %d" % _firstGo(res[1][0]))


## One hold, one blow (the stand-in, 2026-12-09): X held 70 ticks at a target 25 bh off: one blow starts, the arrival's lunge, and after it
## lands holding on throws nothing more. A Simple layout's one button (light, the medium from 12 ticks held, the heavy from 28, each with its
## hold edge): the arrival throws the weight held then (the medium: the Simple layouts' Heavy), and the edge at 28 throws nothing. The control:
## a fresh press of Y after the arrival, X still held, does throw (a new choice).
func _t16once() -> void:
	var res: Array = []
	for mode in ["x", "simple", "y"]:
		_tOn(true)
		_hOn(true)
		var S := _stage([[25.0, 0.0, 2]], 1.0)
		_aim(S, 2)
		var starts: int = 0
		var w: int = 0
		var landed: bool = false
		for t in range(70):
			var i := SimIntent.new()
			i.light = t == 0
			if mode == "simple":
				i.lightHeld = t < 12
				i.heavyHeld = t >= 12 and t < 28
				i.sigHeld = t >= 28
				i.upgrade = 1 if t == 12 else (2 if t == 28 else 0)
			else:
				i.lightHeld = true
				if mode == "y" and t == 50:
					i.heavy = true
					i.heavyHeld = true
			var x: Dictionary = _hstep(S, i)
			for b in x.blow:
				if b[0] == "start":
					starts += 1
					if w == 0:
						w = int(x.w)
			landed = landed or (starts > 0 and int(x.at) == 0)
		res.append([starts, w, landed])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	ok(res[0][0] == 1 and res[0][2], "T16 once: X held 70 ticks throws one blow of its own, the arrival's (%d started; with blow.held on, the flurry that follows it starts none: held_check has those)" % res[0][0])
	ok(res[1][0] == 1 and res[1][1] == 2, "T16 once: a Simple layout's held button: the arrival throws the weight then held (weight %d: the medium, the Simple layouts' Heavy), and its later hold edge throws nothing (%d started)" % [res[1][1], res[1][0]])
	ok(res[2][0] == 2, "T16 once, the control: a fresh Y after the arrival, X still held, is a new choice and throws (%d started)" % res[2][0])


## A target that falls to the partner mid-flight (the stand-in, 2026-12-09) gives the knock and tap of any fall the player didn't cause: the
## change said fall with own 0, as a fall the check makes, and the flight stops, said fell.
func _t16partner(hticks: int) -> void:
	var res: Array = []
	for by in ["partner", "check"]:
		_tOn(true)
		_hOn(true)
		var S := _stage([[25.0, 0.0, 2], [8.0, 0.0, 1]], 1.0, by == "partner")
		_aim(S, 2)
		var fellBy: Callable = (func(T): DirHorde._fell(T, T.fighters[1], T.fighters[2], 1)) if by == "partner" else (func(T): DirHorde.fell(T, 2, 1))
		var rec: Array = _hrun(S, hticks + 6, 0, 0.0, null, hticks + 2, fellBy)
		res.append(rec[hticks + 2])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	var a: Dictionary = res[0]
	var b: Dictionary = res[1]
	ok(a.cues.size() == 1 and a.cues[0][0] == "fall" and String(a.cues[0][1]).ends_with("|0") and a.cues == b.cues and a.hc == [["stop", "fell"]] and b.hc == a.hc,
			"T16 partner: the target falls to the partner mid-flight: said %s, as a fall the check makes (%s); the flight stops, said %s" % [str(a.cues), str(b.cues), str(a.hc)])


## An enemy on him is checked only as the flight starts (Game Design, 2026-12-09, decision 5): a flight at a target 29 bh off passes 1.5 bh from
## a body that doesn't swing (6 bh along, 1.5 bh up), and flies on, still after its target, to the lunge at it. The control: let go beside that
## body and press X there: it is hit, said press.
func _t16pass() -> void:
	var res: Array = []
	var trade: float = float(DirInterrupt.data().target.tradeBh) * BHU
	for ctl in [false, true]:
		_tOn(true)
		_hOn(true)
		var S := _stage([[29.0, 0.0, 2], [6.0, 1.5, 1]], 1.0)
		_aim(S, 2)
		var A = S.fighters[0]
		var B = S.fighters[3]
		var near: int = 0
		var stayed: bool = true
		var arrived: bool = false
		var pr: Dictionary = {}
		for t in range(60):
			var i := SimIntent.new()
			i.light = t == 0
			i.lightHeld = true
			var x: Dictionary = _hstep(S, i)
			if int(x.go) == 1 and DirBands.dist(A, B) <= trade:
				near += 1
				stayed = stayed and x.has and int(x.mark) == 2
				if ctl:
					_hstep(S, SimIntent.new())
					pr = _hstep(S, _x())
					break
			if x.hc == [["stop", "arrived"]]:
				arrived = x.blow.size() >= 1 and x.blow[0] == ["start", String(S.fighters[2].keys)]
				break
		res.append([near, stayed, arrived, pr, String(B.keys)])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	ok(res[0][0] > 0 and res[0][1] and res[0][2], "T16 pass: a flight passes within tradeBh of a body that doesn't swing (%d ticks), and flies on after its target to the lunge at it" % res[0][0])
	var pr: Dictionary = res[1][3]
	ok(not pr.is_empty() and pr.cues == [["press", res[1][4] + "|1|0"]] and pr.blow.size() >= 1 and pr.blow[0] == ["start", res[1][4]],
			"T16 pass, the control: let go beside that body and press X there: it is hit, said %s %s" % [str(pr.get("cues", [])), str(pr.get("blow", []))])


## The faced body falls during the count, and the only other body is behind (Game Design, 2026-12-09, decision 6): nobody, the nearest 20 bh in
## front (faced by the press's turn), another 24 bh behind; the faced one falls at tick 5 (the check's stand-in for a blow). After hold.ticks the
## hold takes the one behind, said hold, and flies at it; let go at tick 12, he has moved under half a body height. The comparison: with no fall
## the hold takes the faced one in front.
func _t16faced(hticks: int) -> void:
	var res: Array = []
	for fall in [true, false]:
		_tOn(true)
		_hOn(true)
		var S := _stage([[20.0, 0.0, 1], [-24.0, 0.0, 1]], 1.0)
		_aim(S, -1, 2)
		var A = S.fighters[0]
		var x0: float = A.x
		var y0: float = A.y
		var k3: String = String(S.fighters[3].keys)
		var rec: Array = _hrun(S, 12, 4, 0.0, null, 5 if fall else -1, func(T): DirHorde.fell(T, 2, 1))
		res.append([rec, k3, SimDetMath.hypot(SimWrap.sdx(x0, A.x), A.y - y0)])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	var rec: Array = res[0][0]
	var at: Dictionary = rec[hticks]
	ok(int(rec[0].mark) == 2 and at.has and int(at.mark) == 3 and at.cues == [["hold", res[0][1] + "|0|0"]] and int(at.go) == 1 and float(at.dx) < 0.0 and float(res[0][2]) < 0.5 * BHU,
			"T16 faced: the faced body falls during the count, the only other one behind: the hold takes it, said %s, and flies at it; let go at tick 12, moved %.1f units (under %.1f)" % [str(at.cues), float(res[0][2]), 0.5 * BHU])
	var c: Dictionary = res[1][0][hticks]
	ok(c.has and int(c.mark) == 2 and float(c.dx) > 0.0, "T16 faced, the comparison: with no fall the hold takes the faced one in front (p%d)" % int(c.mark))


## QA's mashers (qa/godot/players.gd's masher: a press of a button every gap ticks on the tick's own count; with tap=N, held N ticks), in
## Pile-On alone from wave 5, flying at the nearest body beyond 2 bh as T14's masher does, 2,000 ticks each: X every 8 (QA's default, a one-tick
## press), X every 8 held 7, Y every 6 held 5, B every 9 held 8, X and Y in turn every 5, each held 9 (a button always down). Flights started:
## 0, reported as a number. The control: T16's holder (holds of 6 to 42 ticks once nobody is in reach) on the same run flies.
func _qmasher(S: SimState, s: int, t: int, gap: int, tap: int, btns: String) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	var a = S.fighters[s]
	var M = _near(S, s)
	if M != null and DirBands.dist(a, M) > 2.0 * BHU:
		i.mx = 1.0 if SimWrap.sdx(a.x, M.x) > 0.0 else -1.0
		i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = DirBands.dist(a, M) > 20.0 * BHU
	var j: int = t / gap
	for q in range(j, maxi(-1, j - 4), -1):
		var since: int = t - q * gap
		var b: String = btns[q % btns.length()]
		var edge: bool = since == 0
		var down: bool = since < tap
		if b == "X":
			i.light = i.light or edge
			i.lightHeld = i.lightHeld or down
		elif b == "Y":
			i.heavy = i.heavy or edge
			i.heavyHeld = i.heavyHeld or down
		else:
			i.sig = i.sig or edge
			i.sigHeld = i.sigHeld or down
	return i


func _t16mash() -> void:
	var out: Array = []
	for c in [[8, 0, "X"], [8, 7, "X"], [6, 5, "Y"], [9, 8, "B"], [5, 9, "XY"], [0, 0, "holder"]]:
		_tOn(true)
		_hOn(true)
		var su: Dictionary = PLAYS.duplicate(true)
		su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
		var S := SimCore.createSim()
		SimCore.newMatch(S, 5, {"p1": false, "p2": true}, su)
		S.horde.wave = 4
		var n: int = 0
		var presses: int = 0
		var was: int = 0
		_hp = [-1, -1]
		for t in range(2000):
			var i: SimIntent = _holder(S, 0, t) if c[2] == "holder" else _qmasher(S, 0, t, c[0], c[1], c[2])
			if i.light or i.heavy or i.sig:
				presses += 1
			S.fighters[0].hp = S.fighters[0].maxhp
			SimCore.step(S, [i, null, null, null, null])
			S.out.fx.clear()
			S.out.feed.clear()
			if S.horde.over != 0:
				break
			var g: int = DirHorde._tg(S.fighters[0], DirHorde.T_GO)
			if g == 1 and was != 1:
				n += 1
			was = g
		out.append([n, presses, "the holder" if c[2] == "holder" else "%s every %d held %d" % [c[2], c[0], c[1]]])
		SimCore.dispose(S)
	_hOn(false)
	_tOn(false)
	var total: int = 0
	var lines: Array = []
	for j in range(5):
		total += int(out[j][0])
		lines.append("%s: %d flights in %d presses" % [out[j][2], out[j][0], out[j][1]])
	print("  mashers: " + "; ".join(lines) + "; the control, " + "%s: %d flights in %d presses" % [out[5][2], out[5][0], out[5][1]])
	ok(total == 0, "T16 mash: QA's mashers in Pile-On start %d flights (expected 0): %s" % [total, "; ".join(lines)])
	ok(int(out[5][0]) > 0, "T16 mash, the control: the holder on the same run starts %d flights" % int(out[5][0]))


## Seeded runs with the holder (two, alone and with two, 4,000 ticks each, from wave 5): 0 chase ticks without the attack held; every chase
## tick after the flier's own target, toward it, never faster than flat out; 0 holds that go nowhere; 0 unexplained target changes, the hold's
## take and the growing leash among the causes. The control: the release blind (tests only, the same two runs), the first row counts.
func _t16runs() -> void:
	var on: Dictionary = {"stops": {}}
	for c in [[5, false, 5], [7, true, 5]]:
		var a: Dictionary = _changesOn(c[0], c[1], 4000, c[2], true)
		print("  seed %d%s, wave %d, hold on %s" % [c[0], " (two)" if c[1] else "", c[2], str(a)])
		for k in a.keys():
			if k == "first" or k == "firstHold":
				if String(on.get(k, "")) == "":
					on[k] = a[k]
			elif k == "stops":
				for q in a.stops.keys():
					on.stops[q] = int(on.stops.get(q, 0)) + int(a.stops[q])
			else:
				on[k] = int(on.get(k, 0)) + int(a[k])
	var b: Dictionary = {"chaseNoHold": 0}
	for c in [[5, false, 5], [7, true, 5]]:   # the control on both of the runs' seatings, so a run whose holder never lets go mid-flight can't leave it proving nothing
		var bb: Dictionary = _changesOn(c[0], c[1], 4000, c[2], true, true)
		print("  seed %d%s, wave %d, hold on, the release blind %s" % [c[0], " (two)" if c[1] else "", c[2], str(bb)])
		b.chaseNoHold += int(bb.chaseNoHold)
	ok(on.chaseNoHold == 0 and on.chaseTicks > 0 and b.chaseNoHold > 0, "T16 runs: 0 chase ticks without the attack held, over %d chase ticks in %d flights (the control, the release blind: %d)" % [on.chaseTicks, on.flights, b.chaseNoHold])
	ok(on.notOwn == 0 and on.wrongWay == 0 and on.tooFast == 0 and on.overHalf > 0, "T16 runs: every chase tick goes after the flier's own target, toward it, never faster than flat out (not its own %d, away %d, too fast %d, lifted past it by rising ground alone %d; its target fell later in the same tick, after the step: %d; the control, a limit of half that: too fast %d)" % [on.notOwn, on.wrongWay, on.tooFast, on.byGround, on.fellLate, on.overHalf])
	ok(on.nowhere == 0 and on.holdsDue > 0, "T16 runs: 0 holds that go nowhere: each of %d presses that found nobody, held %d ticks with nothing ending it and a body in the fight, flies or lunges %s" % [on.holdsDue, int(DirInterrupt.data().target.hold.ticks), on.firstHold])
	ok(on.unexplained == 0 and on.silent == 0, "T16 runs: 0 target changes unexplained or unsaid with the hold on (the hold's take %d, an enemy on him at the hold's tick %d, pointed %d, fell %d, the leash %d, escape %d, a press %d) %s" % [on.hold, on.onYou, on.point, on.fall, on.leash, on.escape, on.press + on.pressFar, on.first])
	ok(on.startNear == 0, "T16 runs: every flight starts with nobody within tradeBh (%d flights; started with an enemy on him: %d)" % [on.flights, on.startNear])
	ok(on.lockTicks == 0, "T16 runs: 0 flight ticks after a hit landed in a hold until the button is let go or pressed again (%d hits landed in a hold; flight ticks after: %d)" % [on.holdHits, on.lockTicks])
	ok(on.secondBlows == 0 and on.arrivals > 0, "T16 runs: one hold throws one blow: 0 more started after an arrival's while the button stays held with no new press, a held X's flurry not counted (%d arrivals; second blows %d). Stops by cause: %s" % [on.arrivals, on.secondBlows, str(on.stops)])


## T17: the ring in Pile-On. A pack body flying flat out never asks the flee swing (Game Design, pile-on-tuning.md section 3 rule 1; the EP's
## horde-flee-swing): a speedster 45 bh from seat 0, flat out away from it, at the flee rule's own tick (swing.json flee.every): no "SWING flee"
## ask in the feed. The negative control: DirSwing.fleePackForTests (the rule as it was) asks it for the same body. The player's own nudge is untouched.
func _t17() -> void:
	print("-- T17: the ring in Pile-On")
	var res: Array = []
	for old in [false, true]:
		DirSwing.fleePackForTests = old
		var S := _stage([[45.0, 0.0, 3]], 1.0)
		var A = S.fighters[0]
		var M = S.fighters[SimHorde.seats]
		var every: int = int(DirSwing.cfg().flee.every)
		var asks: int = 0
		var flat: bool = false
		var at: int = -1
		for k in range(every + 2):
			M.x = SimWrap.wrap(A.x + 45.0 * BHU)
			M.y = A.y
			M.state = "free"
			var i := SimIntent.new()
			i.dash = true
			i.mx = 1.0
			M.input = i
			M.vx = SimFighter.flightSpeed(S, M, true)
			M.vy = 0.0
			if DirBrawl._now(S) % every == 0 and not S.swing.active:
				flat = DirSwing._flat(S, M) and M.ai != null and absf(SimWrap.sdx(M.x, DirBrawl.rivalOf(S, M).x)) > float(DirSwing.cfg().flee.minGap)
				DirSwing._fleeTick(S)
				at = DirBrawl._now(S)
			for l in S.out.feed:
				if String(l.tag) == "SWING flee":
					asks += 1
			S.out.feed.clear()
			S.out.fx.clear()
			if at >= 0:
				break
			SimCore.step(S, [SimIntent.new(), null, null, null, null])
		res.append([asks, flat, at, DirSwing.on(S)])
		SimCore.dispose(S)
	DirSwing.fleePackForTests = false
	ok(res[0][1] and res[0][2] >= 0 and res[0][3] and res[0][0] == 0, "T17 flee: a speedster 45 bh off, flat out away from seat 0, at the flee rule's tick (%d): no flee swing asked (%d asks; flat out %s, the ring on %s)" % [res[0][2], res[0][0], str(res[0][1]), str(res[0][3])])
	ok(res[1][1] and res[1][0] >= 1, "T17 flee, the negative control: the rule as it was (DirSwing.fleePackForTests) asks it for the same body (%d asks)" % res[1][0])
	_t17nudge()


## The nudge (the EP's horde-nudge): with no human flying flat out, a pack body is never the nudge's flier (DirSwing._flyer). A speedster 45 bh
## off, flat out away from seat 0, the player still: no flier; the negative control (DirSwing.nudgePackForTests, the rule as it was) reads the
## speedster. The player's own nudge is untouched: seat 0 flying flat out as well is the flier, with the rule and with the control.
func _t17nudge() -> void:
	var res: Array = []
	for old in [false, true]:
		DirSwing.nudgePackForTests = old
		var S := _stage([[45.0, 0.0, 3]], 1.0)
		var A = S.fighters[0]
		var M = S.fighters[SimHorde.seats]
		var rb: float = float(DirSwing.cfg().nudge.rivalBeyond)
		M.x = SimWrap.wrap(A.x + 45.0 * BHU)
		M.y = A.y
		M.state = "free"
		var i := SimIntent.new()
		i.dash = true
		i.mx = 1.0
		M.input = i
		M.vx = SimFighter.flightSpeed(S, M, true)
		var mFlat: bool = DirSwing._flat(S, M) and absf(SimWrap.sdx(M.x, DirBrawl.rivalOf(S, M).x)) > rb
		var still: int = S.fighters.find(DirSwing._flyer(S))   # the flier with the player still: -1 none
		var R0 = DirBrawl.rivalOf(S, A)   # the player flies flat out too, its rival set past rivalBeyond for the check
		if absf(SimWrap.sdx(A.x, R0.x)) <= rb:
			R0.x = SimWrap.wrap(A.x - 60.0 * BHU)
		A.state = "free"
		var j := SimIntent.new()
		j.dash = true
		j.mx = 1.0
		A.input = j
		A.vx = SimFighter.flightSpeed(S, A, true)
		var aFlat: bool = DirSwing._flat(S, A) and absf(SimWrap.sdx(A.x, R0.x)) > rb
		var flying: int = S.fighters.find(DirSwing._flyer(S))
		res.append([mFlat, still, flying, aFlat, S.fighters.find(M)])
		SimCore.dispose(S)
	DirSwing.nudgePackForTests = false
	var a: Array = res[0]
	var b: Array = res[1]
	ok(a[0] and a[1] == -1, "T17 nudge: a speedster 45 bh off, flat out, the player still: the nudge reads no flier (the speedster flat out %s; flier %d)" % [str(a[0]), a[1]])
	ok(b[0] and b[1] == b[4], "T17 nudge, the negative control: the rule as it was (DirSwing.nudgePackForTests) reads the speedster (flier %d, the speedster %d)" % [b[1], b[4]])
	ok(a[3] and b[3] and a[2] == 0 and b[2] == 0, "T17 nudge: the player's own nudge is untouched: flying flat out, the player is the flier with the rule and with the control (%d, %d)" % [a[2], b[2]])

## T18: the roof send's horde side (Game Design's rulings 2026-12-11 sections 1, 1b, 4 and 5; World's WorldBrunt roof calls; one switch, World's
## data/biomes/roof.json, off on main). The start town read after Simulation's setup move; a felled pack body offered ROOF SMASH, inside reach and the
## cone; the ration and the town's longer one; a fight's launch never offered one; the fold (its side, its places, never the player moved); the force
## lever; the no-offer read (its reasons, and that reading them changes nothing); off, nothing of it.
func _t18() -> void:
	print("-- T18: the roof send, the horde's side")
	var d: Dictionary = SimHorde.data()
	var keepBonus: float = float(d.roof.bonus)
	var keepMul: float = float(d.roof.forceMul)
	var keepPlaces: int = int(d.roof.fold.places)
	# the start: on, Simulation's setup has the first seat on World's spot; the director's read finds that spot (moving nothing), keeps the town, says it
	var st: Array = []
	for on in [true, false]:
		WorldBrunt.setRoof(on)
		var S := SimCore.createSim()
		SimCore.newMatch(S, 21, {"p1": false, "p2": true}, {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "v2": [true, true]})
		var A = S.fighters[0]
		var x0: float = A.x
		var p: Dictionary = WorldBrunt.roofStart(S, A.x)
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		var said: bool = false
		for l in S.out.feed:
			if String(l.tag) == "PILE-ON START" and String(l.sub).begins_with("by a town"):
				said = true
		st.append([x0, A.x, float(p.x), bool(p.ok), DirHorde._tg(A, DirHorde.T_RPLACE), DirHorde._tg(A, DirHorde.T_RHOUSE), said])
		SimCore.dispose(S)
	ok(st[0][3] and absf(SimWrap.sdx(st[0][0], st[0][2])) < 1.0 and absf(SimWrap.sdx(st[0][0], st[0][1])) < 200.0 and st[0][4] > 0 and st[0][5] > 0 and st[0][6],
			"T18 start: on, the first seat starts on World's spot (%.0f units off it, by Simulation's setup); the first tick moves it %.0f; the town kept (%d houses standing near the spot), said in the feed (%s)" % [absf(SimWrap.sdx(st[0][0], st[0][2])), absf(SimWrap.sdx(st[0][0], st[0][1])), st[0][5], str(st[0][6])])
	ok(st[1][4] == 0, "T18 start, off: no town kept")
	# a staged fall over the start town's houses, the roof bonus forced up so an offer is taken: offered, taken, inside reach and the cone
	WorldBrunt.setRoof(true)
	d.roof.bonus = 1000.0
	var got: Dictionary = {}
	var scenes: Array = []   # World's spot first, then along the street 2 bh at a time: with World's box (10 bh below and aside of the sender, section 8a) the spot itself may have no house the box lets in
	for j in [0, -2, 2, -4, 4, -6, 6, -8, 8, -10, 10, -12, 12]:
		for up in [8.0, 12.0, 5.0, 16.0]:
			scenes.append([up, j])
	for face in [1.0, -1.0]:
		for sc in scenes:
			var up: float = float(sc[0])
			if not got.is_empty():
				break
			var S := _stage([[1.5, 0.0, 1]], face)
			var A = S.fighters[0]
			var M = S.fighters[SimHorde.seats]
			var p: Dictionary = WorldBrunt.roofStart(S, A.x)
			A.x = SimWrap.wrap(float(p.x) + float(sc[1]) * BHU)
			A.y = WorldTerrain.groundY(S, A.x) + up * BHU
			A.face = face
			M.x = SimWrap.wrap(A.x + face * 1.5 * BHU)
			M.y = A.y
			S.out.fx.clear()
			DirHorde._fell(S, A, M, 3)
			var why: String = DirLaunch.roofWhy
			for e in S.out.fx:
				if String(e.type) == "launch_plan" and int(e.target) == S.fighters.find(M):   # (the body: with flight on its fall has moved it to a flight slot)
					var t: String = String(e.text)
					if t.contains("ROOF SMASH"):
						var bi: int = int(t.split("ROOF SMASH#")[1].split(" ")[0])
						var b = S.buildings[bi]
						var along: float = absf(SimWrap.sdx(M.x, b.x)) - WorldBrunt.widthX(b) * 0.5
						got = {"chosen": String(e.chosen), "along": along, "fwd": SimWrap.sdx(M.x, b.x) * face > 0.0, "roof": WorldStructures.baseY(S, b) + WorldStructures.curH(b) < M.y, "tick": S.tick, "up": up, "j": float(sc[1]), "face": face, "T": DirHorde._tg(A, DirHorde.T_ROOF), "why": why, "v1": SimDetMath.hypot(M.vx, M.vy)}
						# the ration: a second fall from the same seat now offers no roof; one after roof.rationTicks does
						var M2 = S.fighters[SimHorde.seats + 1]
						SimHorde.fresh(S, SimHorde.seats + 1, "REFERENCE", SimWrap.wrap(A.x + face * 1.5 * BHU), A.y)
						M2.out = false
						SimHorde.clearBody(M2.hd)
						M2.hd.kind = 1
						M2.hd.worth = 1.0
						S.out.fx.clear()
						DirHorde._fell(S, A, M2, 3)
						got.second = _planText(S, M2)
						A.act.dirI[DirHorde._tb() + DirHorde.T_ROOF] = S.tick + 1 - int(d.roof.rationTicks)   # as if the last roof send was rationTicks ago
						var M3 = S.fighters[SimHorde.seats + 2]
						SimHorde.fresh(S, SimHorde.seats + 2, "REFERENCE", SimWrap.wrap(A.x + face * 1.5 * BHU), A.y)
						M3.out = false
						SimHorde.clearBody(M3.hd)
						M3.hd.kind = 1
						M3.hd.worth = 1.0
						S.out.fx.clear()
						DirHorde._fell(S, A, M3, 3)
						got.third = _planText(S, M3)
						# a fight's launch (the default: roof false) on the same scene offers none; the control, roof true, does
						var force: float = SimPower.sendForce(S, A, 1800.0, "koFallback")
						var M4 = S.fighters[SimHorde.seats + 2]
						M4.x = SimWrap.wrap(A.x + face * 1.5 * BHU)
						M4.y = A.y
						got.fight = DirLaunch.chooseLaunch(S, A, M4, force).all.map(func(k): return String(k.name))
						got.fightCtl = DirLaunch.chooseLaunch(S, A, M4, force, false, "", 0, true, false, false, 7, true, 1000.0).all.map(func(k): return String(k.name))
			SimCore.dispose(S)
	var reach: float = float(WorldBrunt.roofCfg().reachBh) * BHU
	ok(not got.is_empty() and String(got.chosen) == "ROOF SMASH" and float(got.along) <= reach and bool(got.fwd) and bool(got.roof) and int(got.T) == int(got.tick) + 1 and String(got.why) == "offered",
			"T18 offer: a felled fodder over the start town's houses is offered ROOF SMASH and, its bonus forced, takes it: the house %.0f units off (reach %.0f), ahead, its roof below; the seat's ration mark set; roofWhy %s (%s)" % [float(got.get("along", -1.0)), reach, str(got.get("why", "")), str(got.get("chosen", "none"))])
	ok(not got.is_empty() and not String(got.second).contains("ROOF SMASH") and String(got.third).contains("ROOF SMASH"),
			"T18 ration: a second fall from the same seat at once offers no roof; one roof.rationTicks (%d) later does (%s | %s)" % [int(d.roof.rationTicks), String(got.get("second", "")).substr(0, 60), String(got.get("third", "")).substr(0, 60)])
	ok(not got.is_empty() and not (got.fight as Array).has("ROOF SMASH") and (got.fightCtl as Array).has("ROOF SMASH"),
			"T18 fight: a fight's launch (chooseLaunch's default) over the same roofs is never offered ROOF SMASH; the control (a pack fall's ask) is (%s | %s)" % [str(got.get("fight", [])), str(got.get("fightCtl", []))])
	# the force lever: the same staged fall at roof.forceMul 1.25 leaves faster than at 1 (aimed and flown at the force it was aimed with)
	if not got.is_empty():
		d.roof.forceMul = 1.25
		var S5 := _stage([[1.5, 0.0, 1]], float(got.face))
		var A5 = S5.fighters[0]
		var M6 = S5.fighters[SimHorde.seats]
		var p5: Dictionary = WorldBrunt.roofStart(S5, A5.x)
		A5.x = SimWrap.wrap(float(p5.x) + float(got.j) * BHU)
		A5.y = WorldTerrain.groundY(S5, A5.x) + float(got.up) * BHU
		A5.face = float(got.face)
		M6.x = SimWrap.wrap(A5.x + float(got.face) * 1.5 * BHU)
		M6.y = A5.y
		S5.out.fx.clear()
		DirHorde._fell(S5, A5, M6, 3)
		var chosen5: String = ""
		for e in S5.out.fx:
			if String(e.type) == "launch_plan" and int(e.target) == S5.fighters.find(M6):
				chosen5 = String(e.chosen)
		var v2: float = SimDetMath.hypot(M6.vx, M6.vy)
		SimCore.dispose(S5)
		d.roof.forceMul = keepMul
		ok(chosen5 == "ROOF SMASH" and v2 > float(got.v1) * 1.1, "T18 force: at roof.forceMul 1.25 the same roof send leaves at %.0f against %.0f at 1 (x%.2f), still ROOF SMASH (%s)" % [v2, float(got.v1), v2 / maxf(1.0, float(got.v1)), chosen5])
	else:
		ok(false, "T18 force: no staged offer to send again at roof.forceMul 1.25")
	d.roof.bonus = keepBonus
	# the town's longer ration: while the start town has fewer than roof.town.minHouses before wave roof.town.beforeWave, a roof send waits roof.town.rationTicks
	var S6 := _stage([[30.0, 0.0, 1]], 1.0)
	var A6 = S6.fighters[0]
	var tc: Dictionary = d.roof.town
	DirHorde._ts(A6, DirHorde.T_RPLACE, 1)
	var rd: Array = []
	for c in [[int(tc.minHouses) - 1, 1, int(d.roof.rationTicks)], [int(tc.minHouses), 1, int(d.roof.rationTicks)], [int(tc.minHouses) - 1, int(tc.beforeWave), int(d.roof.rationTicks)], [int(tc.minHouses) - 1, 1, int(tc.rationTicks)]]:
		DirHorde._ts(A6, DirHorde.T_RHOUSE, int(c[0]))
		S6.horde.wave = int(c[1])
		DirHorde._ts(A6, DirHorde.T_ROOF, S6.tick + 1 - int(c[2]))
		rd.append(DirHorde._roofReady(S6, A6))
	SimCore.dispose(S6)
	ok(rd == [false, true, true, true], "T18 town: %d ticks after a roof send, with %d houses standing in wave 1 the ration is still closed; with %d open; in wave %d open; %d ticks after, open (%s)" % [int(d.roof.rationTicks), int(tc.minHouses) - 1, int(tc.minHouses), int(tc.beforeWave), int(tc.rationTicks), str(rd)])
	# the fold's read: the side of the seat facing its nearest house in roof reach; none where no house is in reach (an x found by stepping round the world)
	var S7 := _stage([[30.0, 0.0, 1]], 1.0)
	var A7 = S7.fighters[0]
	var p7: Dictionary = WorldBrunt.roofStart(S7, A7.x)
	var sides: Array = []
	var foundNone: bool = false
	for at in [float(p7.x), -1.0]:
		var x: float = at
		if at < 0.0:
			for j in range(1, 200):
				x = SimWrap.wrap(float(p7.x) + float(j) * 47.0 * BHU)
				A7.x = x
				A7.y = WorldTerrain.groundY(S7, x) + 10.0 * BHU
				if WorldBrunt.roofCandidates(S7, A7).is_empty():
					foundNone = true
					break
		A7.x = x
		A7.y = WorldTerrain.groundY(S7, x) + 10.0 * BHU
		var c7: Array = WorldBrunt.roofCandidates(S7, A7)
		while S7.tick % int(d.roof.fold.everyTicks) != 0:
			S7.tick += 1
		DirHorde._roofRead(S7)
		var want: int = 0 if c7.is_empty() else (1 if SimWrap.sdx(A7.x, S7.buildings[int(c7[0])].x) >= 0.0 else -1)
		sides.append([signi(DirHorde._tg(A7, DirHorde.T_RNEAR)), want, c7.size(), [DirHorde._foldSide(S7, A7, SimHorde.seats), DirHorde._foldSide(S7, A7, SimHorde.seats + 1), DirHorde._foldSide(S7, A7, SimHorde.seats + 2)]])
	SimCore.dispose(S7)
	ok(sides[0][2] > 0 and sides[0][0] == sides[0][1] and sides[0][0] != 0 and sides[0][3] == [float(sides[0][0]), float(sides[0][0]), 0.0],
			"T18 fold: by the start town (%d houses in roof reach) the seat's fold side faces the nearest (%d, want %d); places 1 and 2 fold to it, the third keeps its own circle (%s)" % [sides[0][2], sides[0][0], sides[0][1], str(sides[0][3])])
	ok(foundNone and sides[1][0] == 0 and sides[1][3] == [0.0, 0.0, 0.0], "T18 fold: where no house is in roof reach, no fold (side %d, places %s)" % [sides[1][0], str(sides[1][3])])
	# the fold never moves the player; it moves the pack (folded against roof.fold.places 0, the side held before each tick)
	var tr: Array = []
	for places in [keepPlaces, 0]:
		d.roof.fold.places = places
		var S3 := _stage([[6.0, 0.0, 1], [-6.0, 0.0, 1]], 1.0)
		var A3 = S3.fighters[0]
		for k in range(SimHorde.seats, SimHorde.seats + 2):
			S3.fighters[k].hd.phase = 2
			S3.fighters[k].hd.ready = S3.tick + 100000   # circling, never winding up: nothing touches the player
		var px: Array = []
		var mx: Array = []
		for t in range(250):
			DirHorde._ts(A3, DirHorde.T_RNEAR, -1)   # the houses held on the seat's back side (the read every everyTicks would put the real side)
			SimCore.step(S3, [SimIntent.new(), null, null, null, null])
			px.append(Vector2(A3.x, A3.y))
			mx.append(S3.fighters[SimHorde.seats].x)
		tr.append([px, mx])
		SimCore.dispose(S3)
	d.roof.fold.places = keepPlaces
	var same: bool = tr[0][0] == tr[1][0]
	var packMoved: bool = tr[0][1] != tr[1][1]
	ok(same and packMoved, "T18 fold: it never moves the player (the player's 250 ticks equal folded and not: %s); it moves the pack (differs: %s)" % [str(same), str(packMoved)])
	# the no-offer read: DirHorde.roofWhyForTests reads a closed ration's fall too, and changes nothing (the run's hash the same with it on and off)
	var hs: Array = []
	var log: Array = []
	var drift: Array = [[], [], [], []]   # at each fall, in body heights: the player from the starting spot, from the nearest house to the side, over that house's roof, and over the ground
	for on in [false, true]:
		DirHorde.roofWhyForTests = on
		DirHorde.roofWhyLog = []
		var su: Dictionary = PLAYS.duplicate(true)
		su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
		var S8 := SimCore.createSim()
		SimCore.newMatch(S8, 33, {"p1": false, "p2": true}, su)
		S8.horde.wave = 2
		var x8: float = S8.fighters[0].x
		for t in range(2400):
			S8.fighters[0].hp = S8.fighters[0].maxhp
			SimCore.step(S8, [_qmasher(S8, 0, t, 12, 1, "XXB"), null, null, null, null])
			while on and drift[0].size() < DirHorde.roofWhyLog.size():
				var h8: Array = _roofNear(S8, S8.fighters[0])
				drift[0].append(int(round(absf(SimWrap.sdx(x8, S8.fighters[0].x)) / BHU)))
				drift[1].append(h8[0])
				drift[2].append(h8[1])
				drift[3].append(int(round((S8.fighters[0].y - WorldTerrain.groundY(S8, S8.fighters[0].x)) / BHU)))
			S8.out.fx.clear()
			S8.out.feed.clear()
		hs.append(str(SimHash.stateHash(S8).gameplay))
		if on:
			log = DirHorde.roofWhyLog.duplicate()
		SimCore.dispose(S8)
	DirHorde.roofWhyForTests = false
	DirHorde.roofWhyLog = []
	var why: Dictionary = {}
	for e in log:
		why[String(e[3])] = int(why.get(String(e[3]), 0)) + 1
	var known: bool = why.keys().all(func(k): return ["no house in reach", "no house ahead", "outside the cone", "no arc plan", "offered", "ration closed"].has(k))
	ok(hs[0] == hs[1] and log.size() > 0 and known, "T18 no-offer read: on, the run's hash is the one it has off (%s, %s); %d felling sends read: %s" % [hs[0], hs[1], log.size(), str(why)])
	print("  T18 read: at each of those falls, in body heights: the player from the starting spot %s; from the nearest house to the side %s (it counts within %s); over that house's roof %s (it counts within %s); over the ground %s" % [str(drift[0]), str(drift[1]), str(WorldBrunt.roofCfg().capAsideBh), str(drift[2]), str(WorldBrunt.roofCfg().capBelowBh), str(drift[3])])
	# off: nothing of it (a pack fall's ask with the switch off offers no roof)
	WorldBrunt.setRoof(false)
	var S4 := _stage([[1.5, 0.0, 1]], 1.0)
	var A4 = S4.fighters[0]
	var M5 = S4.fighters[SimHorde.seats]
	var offAll: Array = DirLaunch.chooseLaunch(S4, A4, M5, SimPower.sendForce(S4, A4, 1800.0, "koFallback"), false, "", 0, true, false, false, 7, true, 1000.0).all.map(func(k): return String(k.name))
	SimCore.dispose(S4)
	ok(not offAll.has("ROOF SMASH") and not DirHorde.roofOn(), "T18 off: with World's switch off, even a pack fall's ask offers no roof (%s)" % str(offAll))


## The launch_plan line of pack body M's fall this tick (its candidates), or "", in whichever slot the fall left it (a flight slot with flight on).
func _planText(S: SimState, M) -> String:
	for e in S.out.fx:
		if String(e.type) == "launch_plan" and int(e.target) == S.fighters.find(M):
			return String(e.text)
	return ""

const T19_SEEDS: Array = [39, 40, 41, 42, 43, 44]
const T19_LIGHTS: int = 10   # set before the row was run (28 December): about a third of what the count saw in these six
const T19_FEW: int = 5       # ... and for the rule as it was


## T19: GB-020, the grunt's shrug (Game Design's rulings 2026-12-11 section 2). A grunt winding up shrugs a light (and a shot counting as one): its
## swing holds, its blow comes on its tick, the hit counts toward its toughness, said horde_shrug. A medium, a heavy or a charged shot spoils it; a
## fodder's wind-up is spoiled by any blow, as before; a light that fells it fells it. Seeded: 0 lights spoil a grunt's wind-up (QA's hard row), with
## DirHorde.noShrugForTests (the rule as it was) as the negative control.
func _t19() -> void:
	print("-- T19: the grunt's shrug (GB-020)")
	var cases: Array = [["a light on a winding bruiser", 2, "blow", 1, true], ["a light on a winding speedster", 3, "blow", 1, true], ["a light on a winding fodder", 1, "blow", 1, false],
			["a medium on a winding bruiser", 2, "blow", 2, false], ["a bolt on a winding bruiser", 2, "bolt", 1, true], ["a charged shot on a winding bruiser", 2, "charged", 2, false]]
	for c in cases:
		var S := _stage([[0.5, 0.0, int(c[1])]], 1.0)
		var A = S.fighters[0]
		var k: int = SimHorde.seats
		var M = S.fighters[k]
		M.hd.kind = int(c[1])
		M.hd.worth = 10.0
		M.hd.phase = 3
		var at: int = S.tick + 30
		M.hd.at = at
		S.horde.mark[k] = 0
		S.horde.mark[0] = k
		S.out.fx.clear()
		var w0: float = M.hd.worth
		if String(c[2]) == "blow":
			A.hd.w = int(c[3])
			A.hd.at = S.tick
			DirHorde._land(S, A)
		else:
			var sh := SimState.Shot.new()
			sh.owner = 0
			sh.kind = String(c[2])
			sh.dmg = 10.0
			sh.x = M.x
			sh.y = M.y
			SimFx.shotHit(S, sh, M, "hit")
			DirHorde.shots(S)
		var said: bool = false
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_shrug" and int(e.actor) == k:
				said = true
		var held: bool = M.hd.phase == 3 and M.hd.at == at
		var counted: bool = M.hd.worth < w0
		var came: bool = false
		if held:
			S.out.fx.clear()
			for t in range(40):
				SimCore.step(S, [SimIntent.new(), null, null, null, null])
				came = came or (M.hd.phase == 4 and S.tick >= at)   # its blow came (_strike: open after it), on or after the tick it was due
				S.out.fx.clear()
				if came:
					break
		if bool(c[4]):
			ok(held and said and counted and came, "T19 %s: its swing holds (the blow's tick kept: %s), the hit counts (%.1f to %.1f), said horde_shrug (%s), and its blow comes on its tick (%s, tick %d of %d)" % [c[0], str(held), w0, M.hd.worth, str(said), str(came), S.tick, at])
		else:
			ok(not held and not said and counted, "T19 %s: it spoils the wind-up (phase %d, the blow's tick %d), no shrug said" % [c[0], M.hd.phase, M.hd.at])
		SimCore.dispose(S)
	# a light that fells a winding grunt fells it (no shrug)
	var S2 := _stage([[0.5, 0.0, 2]], 1.0)
	var A2 = S2.fighters[0]
	var M2 = S2.fighters[SimHorde.seats]
	M2.hd.kind = 2
	M2.hd.worth = 1.0
	M2.hd.phase = 3
	M2.hd.at = S2.tick + 30
	S2.horde.mark[SimHorde.seats] = 0
	S2.horde.mark[0] = SimHorde.seats
	S2.out.fx.clear()
	A2.hd.w = 1
	A2.hd.at = S2.tick
	DirHorde._land(S2, A2)
	var shrugged: bool = false
	for e in S2.out.fx:
		if e.type == "cue" and String(e.kind) == "horde_shrug":
			shrugged = true
	ok((M2.out or M2.hd.phase == 6) and not shrugged, "T19 a light that fells a winding bruiser (its last point) fells it, no shrug said (phase %d, out %s)" % [M2.hd.phase, str(M2.out)])
	SimCore.dispose(S2)
	# seeded: a masher of X from wave 3 (bruisers and speedsters in the pack): every light landing on a winding grunt leaves its swing whole. Six matches
	# of 3,000 ticks, since one alone can pass without a single such light (0 to 17 each, and 28 to 37 in the six, by the count of 28 December). The rule
	# as it was: the same matches, until T19_FEW are spoiled.
	var got: Array = [0, 0, 0]
	for sd in T19_SEEDS:
		var r: Array = _shrugRun(sd, 3000)
		for q in range(3):
			got[q] += r[q]
	ok(got[0] >= T19_LIGHTS and got[1] == 0 and got[2] > 0, "T19 seeded: an X masher from wave 3, %d matches: %d lights on a winding grunt (%d or more wanted), %d spoiled its wind-up (QA's hard row: 0); %d shrugs said" % [T19_SEEDS.size(), got[0], T19_LIGHTS, got[1], got[2]])
	var was: Array = [0, 0, 0]
	var played: int = 0
	DirHorde.noShrugForTests = true
	for sd in T19_SEEDS:
		if was[1] >= T19_FEW:
			break
		played += 1
		var r: Array = _shrugRun(sd, 3000)
		for q in range(3):
			was[q] += r[q]
	DirHorde.noShrugForTests = false
	ok(was[1] >= T19_FEW, "T19 seeded, the negative control (DirHorde.noShrugForTests, the rule as it was), %d matches: %d lights on a winding grunt, %d spoiled (%d or more wanted)" % [played, was[0], was[1], T19_FEW])


## One seeded run for T19: X mashed every 8 ticks from wave 3. Returns [lights landing on a winding grunt, of them the ones that spoiled its
## wind-up without felling it, horde_shrug cues said].
func _shrugRun(seed: int, ticks: int) -> Array:
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, su)
	S.horde.wave = 2
	var lights: int = 0
	var spoiled: int = 0
	var shrugs: int = 0
	for t in range(ticks):
		var winding: Dictionary = {}
		for k in range(SimHorde.seats, S.fighters.size()):
			var M = S.fighters[k]
			if not M.out and M.hd.kind != 1 and M.hd.phase == 3:
				winding[k] = M.hd.at
		S.fighters[0].hp = S.fighters[0].maxhp
		SimCore.step(S, [_qmasher(S, 0, t, 8, 1, "X"), null, null, null, null])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_shrug":
				shrugs += 1
			if e.type == "damage" and bool(e.number) and String(e.kind) == "light" and int(e.attacker) >= 0 and int(e.attacker) < SimHorde.seats and winding.has(int(e.victim)):
				lights += 1
				var M = S.fighters[int(e.victim)]
				if not M.out and (M.hd.phase == 2 or M.hd.phase == 5):   # back to the crowd or reeling: spoiled (its blow coming that tick is phase 4; felled or sent is out or 6)
					spoiled += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if SimCore.ended(S):
			break
	SimCore.dispose(S)
	return [lights, spoiled, shrugs]


## T20: GB-019, the refill at the fall (Game Design's rulings 2026-12-11 section 2; Simulation's flight slots, sim/core/horde.gd carry and
## docs/sim/fall-flight-api.md; horde.json flight, off on main, the setup's "hordeFlight" here). A medium or heavy fall carries the body into its
## seat's flight slot and its place refills respawn.ticks later while it flies on; the flier lands and its slot parks with nothing to refill; with
## both of a seat's slots busy the next keeps its place, as today; a light fall carries nothing; a flier counts toward no seat's pack; off,
## nothing of it. Seeded: with heavies, more places are in the fight with it on.
func _t20() -> void:
	print("-- T20: the refill at the fall (GB-019)")
	var FL: Dictionary = {"hordeFlight": true}
	var NO: Dictionary = {"hordeFlight": false}
	var pe: int = SimHorde.placeEnd()
	var rt: int = int(SimHorde.data().respawn.ticks)
	# a heavy fall, on: carried into seat 0's first flight slot, said; the place refills respawn.ticks later while the flier flies; it lands and parks
	var S := _stage([[1.5, 0.0, 1]], 1.0, false, FL)
	S.horde.mix = PackedInt32Array([6, 0, 0])
	var k: int = SimHorde.seats
	var M = S.fighters[k]
	var t0: int = S.tick
	DirHorde._fell(S, S.fighters[0], M, 3)
	var carried: bool = S.fighters[pe] == M and M.hd.phase == 6 and not M.out
	var said: bool = false
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "horde_carry" and int(e.actor) == pe and String(e.text) == str(k):
			said = true
	var placeT: int = S.fighters[k].hd.t
	var back: int = -1
	var landed: int = -1
	var slotT: int = -99
	var stayOut: bool = true
	for t in range(900):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		if back < 0 and not S.fighters[k].out:
			back = S.tick - t0
		if landed < 0 and S.fighters[pe].out:
			landed = S.tick - t0
			slotT = S.fighters[pe].hd.t
		elif landed >= 0 and not S.fighters[pe].out:
			stayOut = false
		if landed >= 0 and S.tick - t0 > landed + 30:
			break
	SimCore.dispose(S)
	ok(carried and said and placeT == t0 + rt and S != null, "T20 heavy: the felled body is in seat 0's flight slot %d, still sent and flying (%s), horde_carry said (%s); its place refills at the fall plus %d (%d)" % [pe, str(carried), str(said), rt, placeT - t0])
	ok(back >= 0 and back <= rt + 1 and landed > back, "T20 heavy: the place is back in the fight %d ticks after the fall while the flier still flies (it lands at %d)" % [back, landed])
	ok(landed > 0 and slotT == 0 and stayOut, "T20 heavy: the flier lands and its slot parks with nothing to refill (hd.t %d; stayed out %s)" % [slotT, str(stayOut)])
	# a medium carries too; a light carries nothing
	var mw: Array = []
	for w in [2, 1]:
		var S2 := _stage([[1.5, 0.0, 1]], 1.0, false, FL)
		S2.horde.mix = PackedInt32Array([6, 0, 0])
		var M2 = S2.fighters[SimHorde.seats]
		DirHorde._fell(S2, S2.fighters[0], M2, w)
		mw.append([S2.fighters[pe] == M2, S2.fighters[pe].out, M2.out])
		SimCore.dispose(S2)
	ok(mw[0][0] and not mw[0][1] and mw[1][1] and not mw[1][0] and mw[1][2], "T20 medium and light: a medium's 1 bh send is carried (%s); a light's drop carries nothing, the slot stays free, the body away at once (%s, %s)" % [str(mw[0][0]), str(mw[1][1]), str(mw[1][2])])
	# three heavies from seat 0 at once: two flight slots, the third keeps its place; seat 1's slots stay free
	var S3 := _stage([[1.5, 0.0, 1], [-1.5, 0.0, 1], [2.5, 0.0, 1]], 1.0, false, FL)
	S3.horde.mix = PackedInt32Array([6, 0, 0])
	var bodies: Array = [S3.fighters[SimHorde.seats], S3.fighters[SimHorde.seats + 1], S3.fighters[SimHorde.seats + 2]]
	for B in bodies:
		DirHorde._fell(S3, S3.fighters[0], B, 3)
	var at: Array = bodies.map(func(B): return S3.fighters.find(B))
	var third = bodies[2]
	var thirdIn: bool = S3.fighters[SimHorde.seats + 2] == third and third.hd.phase == 6 and not third.out
	var seat1Free: bool = S3.fighters[pe + 2].out and S3.fighters[pe + 3].out
	SimCore.dispose(S3)
	ok(at == [pe, pe + 1, SimHorde.seats + 2] and thirdIn and seat1Free, "T20 two a seat: three heavies at once take seat 0's two flight slots and the third flies on in its place (%s); seat 1's slots stay free (%s)" % [str(at), str(seat1Free)])
	# a flier counts toward no seat's pack: two players, one body marking seat 0 felled and carried, no other body: the next arrival goes to seat 0
	# (the smaller due breaks the tie of none against none); the control, flight off, leaves the sent body in its place, counted for seat 0
	var mk: Array = []
	for fl in [true, false]:
		var S4 := _stage([[1.5, 0.0, 1]], 1.0, true, FL if fl else NO)
		S4.fighters[1].out = false
		S4.fighters[0].hd.due = 0
		S4.fighters[1].hd.due = 100
		var M4 = S4.fighters[SimHorde.seats]
		S4.horde.mark[SimHorde.seats] = 0
		DirHorde._fell(S4, S4.fighters[0], M4, 3)
		mk.append(DirHorde._markFor(S4))
		SimCore.dispose(S4)
	ok(mk == [0, 1], "T20 counting: a flier counts toward no seat's pack (the next arrival's seat %d with it on; %d with it off, the sent body still in its place)" % [mk[0], mk[1]])
	# off: no flight slot, the sent body keeps its place
	var S5 := _stage([[1.5, 0.0, 1]], 1.0, false, NO)
	var M5 = S5.fighters[SimHorde.seats]
	DirHorde._fell(S5, S5.fighters[0], M5, 3)
	var offOk: bool = S5.fighters.size() == pe and S5.fighters[SimHorde.seats] == M5 and M5.hd.phase == 6 and not M5.out
	SimCore.dispose(S5)
	ok(offOk, "T20 off: a horde match has its five slots and a heavy's felled body flies on in its place, as before")
	# seeded: an X X B pad from wave 3, on against off: places in the fight (arrived, not sent) per tick, and the fliers a seat
	var res: Array = []
	for fl in [true, false]:
		var su: Dictionary = PLAYS.duplicate(true)
		su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
		su.merge(FL if fl else NO, true)
		var S6 := SimCore.createSim()
		SimCore.newMatch(S6, 41, {"p1": false, "p2": true}, su)
		S6.horde.wave = 2
		var inFight: int = 0
		var ticks: int = 0
		var most: int = 0
		var carries: int = 0
		for t in range(3600):
			S6.fighters[0].hp = S6.fighters[0].maxhp
			SimCore.step(S6, [_qmasher(S6, 0, t, 12, 1, "XXB"), null, null, null, null])
			for e in S6.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_carry":
					carries += 1
			S6.out.fx.clear()
			S6.out.feed.clear()
			if S6.horde.rest > 0 or S6.horde.over != 0:
				continue
			ticks += 1
			var fly: int = 0
			for j in range(SimHorde.seats, S6.fighters.size()):
				var f = S6.fighters[j]
				if j < pe and not f.out and f.hd.phase >= 2 and f.hd.phase <= 5:
					inFight += 1
				elif j >= pe and not f.out:
					fly += 1
			most = maxi(most, fly)
		res.append([float(inFight) / maxf(1.0, float(ticks)), most, carries])
		SimCore.dispose(S6)
	ok(res[0][0] > res[1][0] and res[0][1] <= 2 and res[0][2] > 0 and res[1][2] == 0,
			"T20 seeded: with heavies, places in the fight %.2f a tick on against %.2f off; %d carried, at most %d flying at once (seat 0's two)" % [res[0][0], res[1][0], res[0][2], res[0][1]])

## T21: the nearest row's allowance for a roof send (Game Design's rulings 2026-12-11 section 6; launch.json roofRow; behind World's roof
## switch). A house that fails the 20 degree cone may still be a roof send's when its centre is within roofRow.depthMax of the blow's line in depth
## and it is bent at most roofRow.coneDeg in plan; past either it stays out. Staged: a fall only the allowance lets into a row-1 house, against the
## allowance off. Seeded with World's pack landing on: QA's hard rows (a roof send more than depthMax off or bent more than coneDeg: 0; with the
## allowance off, none bent more than 20 degrees), and the rows of the houses the cone turns away.
func _t21() -> void:
	print("-- T21: the roof send's row allowance")
	var L: Dictionary = DirLaunch.data()
	var rr: Dictionary = L.roofRow
	var keepOn: bool = bool(rr.enabled)
	var d: Dictionary = SimHorde.data()
	var keepBonus: float = float(d.roof.bonus)
	var t20: float = 0.36397023   # tan 20 degrees
	var tMax: float = SimDetMath.sin(float(rr.coneDeg) * SimMathx.PI / 180.0) / SimDetMath.cos(float(rr.coneDeg) * SimMathx.PI / 180.0)
	WorldBrunt.setRoof(true)
	d.roof.bonus = 1000.0
	DirLaunch.roofConeLogOn = true
	DirLaunch.roofConeLog = []
	# staged: a felled fodder by the start town, swept over places and heights until the house offered is one only the allowance lets in
	var got: Dictionary = {}
	var bounds: Array = [0, 0, 0]   # let in, let in and inside the bounds, turned away past a bound
	for face in [1.0, -1.0]:
		for up in [5.0, 8.0, 12.0]:
			for j in range(-12, 13):
				if not got.is_empty():
					break
				var S := _stage([[1.5, 0.0, 1]], face)
				var A = S.fighters[0]
				var M = S.fighters[SimHorde.seats]
				var p: Dictionary = WorldBrunt.roofStart(S, A.x)
				A.x = SimWrap.wrap(float(p.x) + float(j) * 2.0 * BHU)
				A.y = WorldTerrain.groundY(S, A.x) + up * BHU
				A.face = face
				M.x = SimWrap.wrap(A.x + face * 1.5 * BHU)
				M.y = A.y
				S.out.fx.clear()
				DirLaunch.roofLast = []
				var scene: Array = [face, up, j]
				DirHorde._fell(S, A, M, 3)
				var last: Array = DirLaunch.roofLast.duplicate()
				var chosen: String = ""
				for e in S.out.fx:
					if String(e.type) == "launch_plan" and int(e.target) == S.fighters.find(M):   # (the body: with flight on its fall has moved it to a flight slot)
						chosen = String(e.chosen)
				if chosen == "ROOF SMASH" and last.size() == 4 and float(last[2]) > t20 * float(last[3]):
					got = {"scene": scene, "last": last}
				SimCore.dispose(S)
	for e in DirLaunch.roofConeLog:
		var inB: bool = float(e[1]) <= float(rr.depthMax) and float(e[2]) <= tMax * float(e[3]) + 1e-6
		if bool(e[4]):
			bounds[0] += 1
			bounds[1] += 1 if inB else 0
		elif not inB:
			bounds[2] += 1
	# the same scene with the allowance off
	var offLast: Array = []
	var offChosen: String = ""
	var offWhy: String = ""
	if not got.is_empty():
		rr.enabled = false
		var sc: Array = got.scene
		var S2 := _stage([[1.5, 0.0, 1]], float(sc[0]))
		var A2 = S2.fighters[0]
		var M2 = S2.fighters[SimHorde.seats]
		var p2: Dictionary = WorldBrunt.roofStart(S2, A2.x)
		A2.x = SimWrap.wrap(float(p2.x) + float(sc[2]) * 2.0 * BHU)
		A2.y = WorldTerrain.groundY(S2, A2.x) + float(sc[1]) * BHU
		A2.face = float(sc[0])
		M2.x = SimWrap.wrap(A2.x + float(sc[0]) * 1.5 * BHU)
		M2.y = A2.y
		S2.out.fx.clear()
		DirLaunch.roofLast = []
		DirHorde._fell(S2, A2, M2, 3)
		offLast = DirLaunch.roofLast.duplicate()
		offWhy = DirLaunch.roofWhy
		for e in S2.out.fx:
			if String(e.type) == "launch_plan" and int(e.target) == S2.fighters.find(M2):
				offChosen = String(e.chosen)
		SimCore.dispose(S2)
		rr.enabled = keepOn
	d.roof.bonus = keepBonus
	var gl: Array = got.get("last", [0.0, 0.0, 0.0, 1.0])
	ok(not got.is_empty() and float(gl[0]) == 1.0 and float(gl[1]) <= float(rr.depthMax), "T21 staged: a felled fodder by the start town is sent into a row-%d house %.0f off the blow's line in depth, bent %.2f (tan; 20 degrees is %.2f, %s is %.2f): the allowance lets it in (%s)" % [int(gl[0]), float(gl[1]), float(gl[2]) / maxf(1.0, float(gl[3])), t20, str(rr.coneDeg), tMax, str(got.get("scene", []))])
	ok(not got.is_empty() and offChosen != "" and (offChosen != "ROOF SMASH" or (offLast.size() == 4 and float(offLast[2]) <= t20 * float(offLast[3]) + 1e-6)), "T21 staged, the allowance off: the same fall takes no house past the 20 degree cone (chose %s; roofWhy %s; house %s)" % [offChosen, offWhy, str(offLast)])
	# seeded, World's pack landing on: every roof send within the bounds; the cone's refusals by row; the allowance off: none past 20 degrees
	_roofStarts()
	# the place: along the towns from today's start, the first with three row-1 houses in the send's reach (_roofPlace), found before anything is played; the player stays by it (_byTown), the same in both arms
	var runs: Array = []
	var su0: Dictionary = PLAYS.duplicate(true)
	su0.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S0 := SimCore.createSim()
	SimCore.newMatch(S0, 33, {"p1": false, "p2": true}, su0)
	var spot: Dictionary = _roofPlace(S0)
	var where: String = "seed 33, planet 7, %s, generation %d, %s" % [WorldPlanetSize.nameOfCols(S0.planetNC), S0.planetGen, String(spot.said)]
	print("  T21 read: " + where)
	SimCore.dispose(S0)
	for on in [true, false]:
		if not spot.ok:
			break
		rr.enabled = on
		WorldBrunt.setPackLand(true)
		DirHorde.roofWhyForTests = true
		DirHorde.roofWhyLog = []
		DirLaunch.roofConeLog = []
		var su: Dictionary = PLAYS.duplicate(true)
		su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
		var S3 := SimCore.createSim()
		SimCore.newMatch(S3, 33, {"p1": false, "p2": true}, su)
		var dx3: float = SimWrap.sdx(S3.fighters[0].x, float(spot.x))
		for q in range(SimHorde.seats):   # the seats to the place, as SimHorde.start moves them to World's
			var P = S3.fighters[q]
			if not P.out:
				P.x = SimWrap.wrap(P.x + dx3)
				P.y = maxf(float(spot.top) + 5.0 * BHU, WorldTerrain.groundY(S3, P.x))
				P.vx = 0.0
				P.vy = 0.0
		for t in range(5400):
			S3.fighters[0].hp = S3.fighters[0].maxhp
			SimCore.step(S3, [_byTown(S3, 0, t, float(spot.x), float(spot.top)), null, null, null, null])
			S3.out.fx.clear()
			S3.out.feed.clear()
		SimCore.dispose(S3)
		var sends: int = 0
		var past: int = 0
		var wide: int = 0
		var whys: Dictionary = {}
		for e in DirHorde.roofWhyLog:
			whys[String(e[3])] = int(whys.get(String(e[3]), 0)) + 1
			if String(e[4]) == "ROOF SMASH" and (e[5] as Array).size() == 4:
				var h: Array = e[5]
				sends += 1
				var bend: float = float(h[2]) / maxf(1.0, float(h[3]))
				if float(h[1]) > float(rr.depthMax) or float(h[2]) > tMax * float(h[3]) + 1e-6:
					past += 1
				if float(h[2]) > t20 * float(h[3]) + 1e-6:
					wide += 1
		var rows: Dictionary = {}
		for e in DirLaunch.roofConeLog:
			if not bool(e[4]):
				var k: String = "row %d" % int(e[0])
				rows[k] = int(rows.get(k, 0)) + 1
			if on:   # the bounds over the seeded run too (World's box: the staged sweep can end at its first house)
				var inB: bool = float(e[1]) <= float(rr.depthMax) and float(e[2]) <= tMax * float(e[3]) + 1e-6
				if bool(e[4]):
					bounds[0] += 1
					bounds[1] += 1 if inB else 0
				elif not inB:
					bounds[2] += 1
		runs.append([sends, past, wide, rows, "%d falls asked %s" % [DirHorde.roofWhyLog.size(), str(whys)]])
	rr.enabled = keepOn
	WorldBrunt.setPackLand(false)
	WorldBrunt.setRoof(false)
	DirHorde.roofWhyForTests = false
	DirHorde.roofWhyLog = []
	DirLaunch.roofConeLogOn = false
	DirLaunch.roofConeLog = []
	ok(bounds[0] > 0 and bounds[1] == bounds[0] and bounds[2] > 0, "T21 bounds: every house the allowance let in was within %s in depth and %s degrees (%d of %d, staged and seeded); %d past a bound turned away" % [str(rr.depthMax), str(rr.coneDeg), bounds[1], bounds[0], bounds[2]])
	if not spot.ok:
		ok(false, "T21 hard row: saw nothing: no place with three row-1 houses in a roof send's reach (%s)" % where)
		return
	ok(runs[0][0] >= 3 and runs[0][1] == 0, "T21 hard row: with pack landing on, the player by the town (%s), %s: %d roof sends (3 at least), %d more than %s off in depth or bent more than %s degrees (0); %d of them bent past 20 degrees by the allowance; the cone's refusals by row %s" % [where, runs[0][4], runs[0][0], runs[0][1], str(rr.depthMax), str(rr.coneDeg), runs[0][2], str(runs[0][3])])
	ok(runs[1][2] == 0, "T21 hard row, the allowance off, the same start and player: %s: %d roof sends, none bent more than 20 degrees (%d); the cone's refusals by row %s" % [runs[1][4], runs[1][0], runs[1][2], str(runs[1][3])])


## T21's player, by the town at x and its roofs at height top: more than 6 body heights to the side, over 8 above the roofs (in the air) or under 2, the stick flies back and nothing is pressed; within that, the masher as ever.
func _byTown(S: SimState, s: int, t: int, hx: float, top: float) -> SimIntent:
	var a = S.fighters[s]
	var side: float = SimWrap.sdx(a.x, hx) / BHU
	var over: float = (a.y - top) / BHU
	var stands: bool = a.y <= WorldTerrain.groundY(S, a.x) + 10.0
	if absf(side) <= 6.0 and over >= 2.0 and (over <= 8.0 or stands):
		return _qmasher(S, s, t, 12, 1, "XXB")
	var i := SimIntent.new()
	i.mode = 0
	i.mx = clampf(side / 2.0, -1.0, 1.0)
	i.my = clampf((5.0 - over) / 2.0, -1.0, 1.0)
	return i


## T21's place: along the towns from where the first seat stands, the first clear, dry spot by a row-1 house with three row-1 houses in the send's own reach (WorldBrunt.roofCandidates) of a body 5 body heights over that house's roof.
## {"ok", "x", "top": that roof's height, "said"}. Moves the first seat about: for a match that's thrown away.
func _roofPlace(S: SimState) -> Dictionary:
	var A = S.fighters[0]
	var x0: float = A.x
	var hs: Array = []
	for k in range(S.buildings.size()):
		var b = S.buildings[k]
		if WorldBrunt.roofTarget(b) and b.row == 1.0 and b.z <= WorldBrunt.BR_Z_FRONT and -b.z <= WorldBrunt.BR_Z_BACK:
			var d: float = SimWrap.sdx(x0, b.x)
			hs.append([d if d >= 0.0 else d + SimConst.W, k])
	hs.sort_custom(func(p, q): return p[0] < q[0] or (p[0] == q[0] and p[1] < q[1]))
	var tried: int = 0
	for h in hs:
		var b = S.buildings[int(h[1])]
		var top: float = WorldStructures.baseY(S, b) + WorldStructures.curH(b)
		for off in [0.0, 600.0, -600.0]:
			var x: float = SimWrap.wrap(b.x + off)
			var g: float = WorldTerrain.groundY(S, x)
			tried += 1
			if g > top + 3.0 * BHU or WorldTerrain.seaAt(S, x) or WorldWater.surfaceAt(S, x) > g + 1.0 or not WorldBrunt.startClearAt(S, x):
				continue
			A.x = x
			A.y = top + 5.0 * BHU
			var near: int = WorldBrunt.roofCandidates(S, A, A).filter(func(q): return S.buildings[int(q)].row == 1.0).size()
			if near >= 3:
				return {"ok": true, "x": x, "top": top, "said": "the place at %.0f, %.0f body heights along from today's start at %.0f: %d row-1 houses in the send's reach, the roof %.1f body heights over the ground there; %d spots tried" % [x, SimWrap.sdx(x0, x) / BHU, x0, near, (top - g) / BHU, tried]}
	return {"ok": false, "x": x0, "top": 0.0, "said": "%d row-1 houses near the fight's plane, %d spots tried" % [hs.size(), tried]}


## Read only, for Game Design (29 December): where World starts a Pile-On, the houses its own rule counts there and the houses a roof send could take, by planet and size.
func _roofStarts() -> void:
	for size in ["medium", "big"]:
		for planet in [7, 4, 5, 9]:
			var su: Dictionary = PLAYS.duplicate(true)
			su.merge({"horde": true, "intro": false, "planet": planet, "planetSize": size, "touch": 2, "planetGen": 3}, true)
			var S := SimCore.createSim()
			SimCore.newMatch(S, 33, {"p1": false, "p2": true}, su)
			var A = S.fighters[0]
			var p: Dictionary = WorldBrunt.roofStart(S, A.x)
			var g: float = WorldTerrain.groundY(S, A.x)
			var stands: float = (A.y - g) / BHU
			A.y = g + float(WorldBrunt.roofCfg().startUpBh) * BHU
			print("  roof starts: planet %d, %s (%d columns), generation %d, start at %.0f (World's pick %.0f, ok %s), the seat %.1f body heights up: World's rule counts %d houses, %d it could send to; the send's reach has %d, from %s up; the nearest house [to the side, below]: %s" % [planet, WorldPlanetSize.nameOfCols(S.planetNC), S.planetNC, S.planetGen, A.x, float(p.x), str(p.ok), stands, int(p.houses), int(p.sends),
				WorldBrunt.roofCandidates(S, A, A).size(), str(WorldBrunt.roofCfg().startUpBh), str(_roofNear(S, A))])
			SimCore.dispose(S)


## The house a roof send could take that is nearest to f along the strip, as WorldBrunt.roofCandidates measures it: [body heights to its near wall, f's over its roof], or [-1, 0] with none on the planet.
func _roofNear(S: SimState, f) -> Array:
	var best: Array = [INF, 0.0]
	for b in S.buildings:
		if not WorldBrunt.roofTarget(b) or b.z - f.z > WorldBrunt.BR_Z_FRONT or f.z - b.z > WorldBrunt.BR_Z_BACK:
			continue
		var d: float = maxf(0.0, absf(SimWrap.sdx(f.x, b.x)) - WorldBrunt.widthX(b) * 0.5)
		if d < float(best[0]):
			best = [d, f.y - WorldStructures.baseY(S, b) - WorldStructures.curH(b)]
	return [int(round(float(best[0]) / BHU)), int(round(float(best[1]) / BHU))] if float(best[0]) < INF else [-1, 0]


## T22: GB-023 (QA's re-read, 2026-12-11): a fall whose carry is refused because both of its seat's flight slots are busy is tried once more
## after the tick's landings, so a slot a flier frees that tick is used. Staged: both slots busy, a third fall refused, a flier lands, the retry
## carries the third. Seeded, with heavies: no fall keeps its place while its seat has a free flight slot at the tick's end; the negative
## control (DirHorde.noCarryRetryForTests, the carry tried once at the fall) does.
func _t22() -> void:
	print("-- T22: a refused carry tried again after the tick's landings (GB-023)")
	var FL: Dictionary = {"hordeFlight": true}
	var pe: int = SimHorde.placeEnd()
	var st: Array = []
	for retry in [true, false]:
		DirHorde.noCarryRetryForTests = not retry
		var S := _stage([[1.5, 0.0, 1], [-1.5, 0.0, 1], [2.5, 0.0, 1]], 1.0, false, FL)
		S.horde.mix = PackedInt32Array([6, 0, 0])
		var B: Array = [S.fighters[SimHorde.seats], S.fighters[SimHorde.seats + 1], S.fighters[SimHorde.seats + 2]]
		DirHorde._retry.clear()
		for b in B:
			DirHorde._fell(S, S.fighters[0], b, 3)
		var held: bool = S.fighters[SimHorde.seats + 2] == B[2] and DirHorde._retry.size() == 1
		DirHorde._away(S, pe, "sent")   # the first flier lands later in the same tick, as the tick's main loop parks it
		DirHorde._carryRetry(S)
		st.append([held, S.fighters.find(B[2]), S.fighters[SimHorde.seats + 2].hd.t - S.tick, DirHorde._retry.size()])
		SimCore.dispose(S)
	DirHorde.noCarryRetryForTests = false
	var rt: int = int(SimHorde.data().respawn.ticks)
	ok(st[0][0] and st[0][1] == pe and st[0][2] == rt and st[0][3] == 0, "T22 staged: the third heavy finds both slots busy and is noted (%s); a flier lands; the retry carries it into the freed slot %d (it is in %d), its place refilling in %d" % [str(st[0][0]), pe, st[0][1], st[0][2]])
	ok(st[1][0] and st[1][1] == SimHorde.seats + 2, "T22 staged, the negative control (the carry tried once at the fall): the third keeps its place (%d)" % st[1][1])
	# seeded: an X X B pad from wave 3, with flight on. The control goes first and takes seeds until a flier lands on a refused carry's tick (about
	# one seed in two: 20 seeds read 9 in about 800 refused, QA's re-read 15 in 788), so a change in timing can't leave it with nothing to find;
	# the rule then plays the same seeds. With Game Design's slower refill (respawn.ticks 30, rulings-2026-12-14.md) it's about one seed in six
	# (4 in 763 refused over 17 seeds, the first at seed 50), so the control may take up to 40 seeds; it stops at its first
	var res: Array = [[0, 0, 0], [0, 0, 0]]
	var seeds: Array = []
	var order: Array = [48, 45, 41, 42, 43, 44, 46, 47]
	for k in range(49, 81):
		order.append(k)
	for retry in [false, true]:
		DirHorde.noCarryRetryForTests = not retry
		var missed: int = 0
		var kept: int = 0
		var carried: int = 0
		for seed in (order if not retry else seeds.duplicate()):
			if not retry:
				if missed > 0:
					break
				seeds.append(seed)
			var su: Dictionary = PLAYS.duplicate(true)
			su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
			su.merge(FL, true)
			var S6 := SimCore.createSim()
			SimCore.newMatch(S6, seed, {"p1": false, "p2": true}, su)
			S6.horde.wave = 2
			_t22run(S6, pe)
			missed += int(S6.get_meta("missed"))
			kept += int(S6.get_meta("kept"))
			carried += int(S6.get_meta("carried"))
			SimCore.dispose(S6)
		res[0 if retry else 1] = [missed, kept, carried]
	DirHorde.noCarryRetryForTests = false
	ok(res[0][0] == 0 and res[0][2] > 0, "T22 seeded (seeds %s): %d falls kept their place while their seat had a flight slot free at the tick's end (0); %d kept it with both busy; %d carried" % [str(seeds), res[0][0], res[0][1], res[0][2]])
	ok(res[1][0] > 0, "T22 seeded, the negative control: %d falls kept their place while their seat had a flight slot free at the tick's end (%d kept in all, %d carried; %d seeds of up to %d)" % [res[1][0], res[1][1], res[1][2], seeds.size(), order.size()])


## One seeded T22 run: 9,000 ticks of X X B; its counts as metadata on the state (missed, kept, carried).
func _t22run(S6: SimState, pe: int) -> void:
	var missed: int = 0
	var kept: int = 0
	var carried: int = 0
	for t in range(9000):
		var before: Array = []
		for j in range(SimHorde.seats, pe):
			before.append(S6.fighters[j] if not S6.fighters[j].out and S6.fighters[j].hd.phase != 6 else null)
		S6.fighters[0].hp = S6.fighters[0].maxhp
		SimCore.step(S6, [_qmasher(S6, 0, t, 12, 1, "XXB"), null, null, null, null])
		for e in S6.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_carry":
				carried += 1
		S6.out.fx.clear()
		S6.out.feed.clear()
		var free: bool = false
		for j in range(pe, pe + SimHorde.perSeat):
			free = free or S6.fighters[j].out
		for i in range(before.size()):
			var b = before[i]
			if b != null and S6.fighters[SimHorde.seats + i] == b and b.hd.phase == 6 and not b.out:
				kept += 1
				if free:
					missed += 1
		if S6.horde.over != 0:
			break
	S6.set_meta("missed", missed)
	S6.set_meta("kept", kept)
	S6.set_meta("carried", carried)


## T23: GB-020's flurry (Game Design's rulings 2026-12-11 section 7; horde.json blow.flurry). A light on a bruiser or a speedster within windowTicks
## of the same seat's last light on that body counts worth of itself, said horde_blow "half"; the first of a flurry counts whole; past the window
## whole again; fodder whole; the other seat's light never makes a half; a bolt counts as a light; a fresh body starts clean; off, all whole.
## Seeded, QA's hard rows: no fodder light half, no half more than windowTicks after the same seat's last light on the body, none from the other
## seat's light; a masher's lights on grunts do go half.
func _t23() -> void:
	print("-- T23: the flurry (GB-020)")
	var fl: Dictionary = SimHorde.data().blow.flurry
	var win: int = int(fl.windowTicks)
	var half: float = float(fl.worth)
	# one seat's lights on one body at given gaps: the worth each took, and the half cues said
	var rows: Array = []
	for c in [["a bruiser, lights 0, +10, +25, +30", 2, [0, 10, 15, 5]], ["a speedster, lights 0, +12, +13", 3, [0, 12, 13]], ["a fodder, lights 0, +5, +5", 1, [0, 5, 5]]]:
		var S := _stage([[0.5, 0.0, int(c[1])]], 1.0)
		var A = S.fighters[0]
		var M = S.fighters[SimHorde.seats]
		M.hd.worth = 100.0
		S.horde.mark[0] = SimHorde.seats
		var took: Array = []
		var cues: int = 0
		for g in c[2]:
			S.tick += int(g)
			S.out.fx.clear()
			var w0: float = M.hd.worth
			A.hd.w = 1
			A.hd.at = S.tick
			DirHorde._pressed(A, S.tick, S.tick)
			DirHorde._land(S, A)
			took.append(w0 - M.hd.worth)
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "half":
					cues += 1
		var seatInts: Array = []
		for q in range(DirHorde.T_RN):
			seatInts.append(DirHorde._tg(M, q))
		rows.append([c[0], took, cues, DirHorde.hasTarget(M), seatInts.max(), DirHorde._tg(M, DirHorde.F_L0), M.act.dirI.size() - DirHorde._tb()])
		SimCore.dispose(S)
	ok(rows[0][1] == [1.0, half, 1.0, half] and rows[0][2] == 2, "T23 %s: %s (the first whole, within %d ticks %s, past them whole), %d said half" % [rows[0][0], str(rows[0][1]), win, str(half), rows[0][2]])
	ok(rows[1][1] == [1.0, half, 1.0] and rows[1][2] == 1, "T23 %s: %s (12 is inside the window, 13 past it)" % [rows[1][0], str(rows[1][1])])
	ok(rows[2][1] == [1.0, 1.0, 1.0] and rows[2][2] == 0, "T23 %s: %s, never half (fodder unchanged)" % [rows[2][0], str(rows[2][1])])
	ok(not rows[0][3] and rows[0][4] == 0 and rows[0][5] > 0 and rows[0][6] == DirHorde.F_N, "T23 apart from a seat's integers: after a flurry the bruiser's seat integers (0 to %d) are all 0 (largest %d), hasTarget is %s; its flurry ints sit at %d and %d (seat 0's %d), its block %d" % [DirHorde.T_RN - 1, rows[0][4], str(rows[0][3]), DirHorde.F_L0, DirHorde.F_L0 + 1, rows[0][5], rows[0][6]])
	# two seats: seat 0's light, seat 1's 5 ticks later (whole), seat 0's 10 after its own (half)
	var S2 := _stage([[0.5, 0.0, 2]], 1.0, true)
	S2.fighters[1].out = false
	S2.fighters[1].x = S2.fighters[0].x
	S2.fighters[1].y = S2.fighters[0].y
	var M2 = S2.fighters[SimHorde.seats]
	M2.hd.worth = 100.0
	S2.horde.mark[0] = SimHorde.seats
	S2.horde.mark[1] = SimHorde.seats
	var tw: Array = []
	for st in [[0, 0], [1, 5], [0, 5]]:
		S2.tick += int(st[1])
		var B = S2.fighters[int(st[0])]
		var w0: float = M2.hd.worth
		B.hd.w = 1
		B.hd.at = S2.tick
		DirHorde._pressed(B, S2.tick, S2.tick)
		DirHorde._land(S2, B)
		tw.append(w0 - M2.hd.worth)
	SimCore.dispose(S2)
	ok(tw == [1.0, 1.0, half], "T23 two seats: seat 0's light, seat 1's 5 ticks later, seat 0's 10 after its own: %s (the other seat's light never makes a half)" % str(tw))
	# a bolt 6 ticks after a light counts half; a fresh body in the same place starts clean
	var S3 := _stage([[0.5, 0.0, 2]], 1.0)
	var A3 = S3.fighters[0]
	var M3 = S3.fighters[SimHorde.seats]
	M3.hd.worth = 100.0
	S3.horde.mark[0] = SimHorde.seats
	A3.hd.w = 1
	A3.hd.at = S3.tick
	DirHorde._pressed(A3, S3.tick, S3.tick)
	DirHorde._land(S3, A3)
	S3.tick += 6
	var w3: float = M3.hd.worth
	var sh := SimState.Shot.new()
	sh.owner = 0
	sh.kind = "bolt"
	sh.dmg = 10.0
	sh.x = M3.x
	sh.y = M3.y
	S3.out.fx.clear()
	SimFx.shotHit(S3, sh, M3, "hit")
	DirHorde.shots(S3)
	var bolt: float = w3 - M3.hd.worth
	S3.tick += 3
	SimHorde.fresh(S3, SimHorde.seats, String(SimHorde.packCfg(2).fighter), M3.x, M3.y)
	var F = S3.fighters[SimHorde.seats]
	F.out = false
	SimHorde.clearBody(F.hd)
	F.hd.kind = 2
	F.hd.phase = 5
	F.hd.t = S3.tick + 100000
	F.hd.worth = 100.0
	A3.hd.w = 1
	A3.hd.at = S3.tick
	DirHorde._pressed(A3, S3.tick, S3.tick)
	DirHorde._land(S3, A3)
	var fresh: float = 100.0 - F.hd.worth
	SimCore.dispose(S3)
	ok(bolt == half and fresh == 1.0, "T23 a bolt 6 ticks after a light counts %s; a fresh body in the same place, hit 3 ticks later, counts %s (whole)" % [str(bolt), str(fresh)])
	# off: every light whole
	fl.enabled = false
	var S4 := _stage([[0.5, 0.0, 2]], 1.0)
	var A4 = S4.fighters[0]
	var M4 = S4.fighters[SimHorde.seats]
	M4.hd.worth = 100.0
	S4.horde.mark[0] = SimHorde.seats
	var off: Array = []
	for g in [0, 4, 4]:
		S4.tick += g
		var w0: float = M4.hd.worth
		A4.hd.w = 1
		A4.hd.at = S4.tick
		DirHorde._land(S4, A4)
		off.append(w0 - M4.hd.worth)
	SimCore.dispose(S4)
	fl.enabled = true
	ok(off == [1.0, 1.0, 1.0], "T23 off: lights 4 ticks apart all whole (%s)" % str(off))
	_t23pace()
	_t23kept()
	_t23roll()
	_t23shown()
	# seeded: QA's hard rows. A one-seat masher (X every 8 ticks) from wave 3, and two seats each pressing X every 15 ticks, 7 apart. The rule is
	# worked out again here from the pads' presses and the throws the game says (horde_blow start), never from its own integers: each seat's light
	# in hand and the one kept behind it, each with its first and last press
	var res: Array = []
	for two in [false, true]:
		var su: Dictionary = PLAYS.duplicate(true)
		su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
		var S5 := SimCore.createSim()
		SimCore.newMatch(S5, 53, {"p1": false, "p2": not two}, su)
		S5.horde.wave = 2
		var last: Dictionary = {}   # [body, seat] -> the last press tick of that seat's last light on it
		var hand: Array = [[-1000, -1000], [-1000, -1000]]
		var kept: Array = [[-1000, -1000], [-1000, -1000]]
		var r := {"halves": 0, "fodder": 0, "late": 0, "other": 0, "missing": 0, "lights": 0, "brokenHalf": 0, "brokenRec": 0, "broke": 0}
		var wasBroken: Dictionary = {}   # the bodies broken before this tick's step: a half said on one is the hard row (the light that breaks one may count half)
		for t in range(5400):
			for s in range(2 if two else 1):
				S5.fighters[s].hp = S5.fighters[s].maxhp
			var ins: Array = [_qmasher(S5, 0, t, 15 if two else 8, 1, "X"), _qmasher(S5, 1, t + 7, 15, 1, "X") if two else null, null, null, null]
			var busy: Array = []
			for s in range(SimHorde.seats):
				busy.append([S5.fighters[s].hd.at != 0 or DirFinish.holding(S5.fighters[s]), S5.fighters[s].hd.buf, S5.fighters[s].state == "free"])   # (in a finish's hold a press is kept too, as behind a blow)
			wasBroken.clear()
			for q in range(SimHorde.seats, S5.fighters.size()):
				if S5.fighters[q].hd != null and DirHorde.broken(S5.fighters[q]):
					wasBroken[S5.fighters[q].get_instance_id()] = true
			SimCore.step(S5, ins)
			for e in S5.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "half":
					for q in range(SimHorde.seats, S5.fighters.size()):
						if String(S5.fighters[q].keys) == String(e.source) and wasBroken.has(S5.fighters[q].get_instance_id()):
							r.brokenHalf += 1
			for q in range(SimHorde.seats, S5.fighters.size()):
				var B5 = S5.fighters[q]
				if B5.hd != null and DirHorde.broken(B5):
					if not wasBroken.has(B5.get_instance_id()):
						r.broke += 1
					for s2 in range(SimHorde.seats):
						r.brokenRec += 1 if DirHorde._tg(B5, DirHorde.F_L0 + s2) != 0 else 0
			for s in range(SimHorde.seats):
				if ins[s] != null and ins[s].light and busy[s][0] and busy[s][2]:
					kept[s] = [S5.tick if busy[s][1] != 1 else kept[s][0], S5.tick]
				elif ins[s] != null and ins[s].light and not busy[s][0]:
					hand[s] = [S5.tick, S5.tick]
			var said: Dictionary = {}
			for e in S5.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "half":
					said[str(int(e.actor)) + "|" + String(e.source)] = int(said.get(str(int(e.actor)) + "|" + String(e.source), 0)) + 1
			for e in S5.out.fx:
				var light: bool = (e.type == "damage" and bool(e.number) and (String(e.kind) == "light" or String(e.kind) == "guard")) or (e.type == "shot_hit" and String(e.outcome) == "hit" and String(e.kind) != "charged")   # (a light a bruiser's guard took is a light too, kind "guard": the game counts it in the flurry; the seats press X alone here, so a seat's guarded blow is a light, and a Pile-On blow's damage event carries no weight)
				if not light:
					continue
				var s: int = int(e.attacker) if e.type == "damage" else int(e.actor)
				var k: int = int(e.victim)
				if s < 0 or s >= SimHorde.seats or k < SimHorde.seats or k >= SimHorde.placeEnd():
					continue
				var M = S5.fighters[k]
				r.lights += 1
				var key: String = str(s) + "|" + String(M.keys)
				var lk: String = str(M.get_instance_id()) + "|" + str(s)
				var wasHalf: bool = int(said.get(key, 0)) > 0
				var gap: int = int(hand[s][0]) - int(last.get(lk, -100000))
				var expect: bool = M.hd.kind != 1 and gap <= win
				if wasHalf:
					r.halves += 1
					said[key] = int(said[key]) - 1
					if M.hd.kind == 1:
						r.fodder += 1
					elif gap > win:
						var near: bool = false
						for q in range(SimHorde.seats):
							var ok2: String = str(M.get_instance_id()) + "|" + str(q)
							near = near or (q != s and last.has(ok2) and int(hand[s][0]) - int(last[ok2]) <= win)
						if near:
							r.other += 1
						else:
							r.late += 1
				elif expect:
					r.missing += 1
				last[lk] = int(hand[s][1])
			for s in range(SimHorde.seats):   # a throw while a blow was on its way, or as a finish's hold ended: the kept press's
				if (busy[s][0] or busy[s][1] != 0) and _seatCues(S5.out.fx, s, "start") > 0:
					hand[s] = kept[s]
			S5.out.fx.clear()
			S5.out.feed.clear()
			if S5.horde.over != 0:
				break
		res.append(r)
		SimCore.dispose(S5)
	var a: Dictionary = res[0]
	var b: Dictionary = res[1]
	ok(a.halves > 0 and a.fodder == 0 and a.late == 0 and a.other == 0 and a.missing == 0, "T23 seeded, one masher (X every 8): %d of %d lights half; hard rows: fodder half %d, half past %d ticks between presses %d, half from the other seat %d (all 0); halves missed %d" % [a.halves, a.lights, a.fodder, win, a.late, a.other, a.missing])
	ok(b.lights > 0 and b.halves == 0, "T23 seeded, two seats each X every 15, 7 apart: %d lights, %d half (0: a steady pace never counts half, and the other seat's lights never do)" % [b.lights, b.halves])
	ok(a.brokenHalf + b.brokenHalf == 0 and a.brokenRec + b.brokenRec == 0, "T23 seeded (rulings-2026-12-20 section 2, the flurry stops at the break): half cues on broken bodies %d, flurry records on broken bodies %d (both 0); breaks seen %d%s" % [a.brokenHalf + b.brokenHalf, a.brokenRec + b.brokenRec, a.broke + b.broke, "" if SimJuggle.enabled() else " (the juggle is off in this state: none to see)"])


## Seat s's horde_blow cues with this text in events.
func _seatCues(fx: Array, s: int, text: String) -> int:
	var n: int = 0
	for e in fx:
		if e.type == "cue" and String(e.kind) == "horde_blow" and int(e.actor) == s and String(e.text) == text:
			n += 1
	return n


## X pressed on these ticks (from the first step) at a still grunt of this kind d body heights off, through the pad: [each light's worth as it
## landed, the tick each landed on].
func _pace(d: float, kind: int, at: Array, ticks: int) -> Array:
	var S := _stage([[d, 0.0, kind]], 1.0)
	S.fighters[SimHorde.seats].hd.worth = 100.0
	var out: Array = _paceOn(S, S.fighters[SimHorde.seats].x, S.fighters[SimHorde.seats].y, at, 0, ticks)
	SimCore.dispose(S)
	return out


## Ticks `from` to `to` of that scene, the grunt held still at (x, y).
func _paceOn(S: SimState, x: float, y: float, at: Array, from: int, to: int) -> Array:
	var took: Array = []
	var when: Array = []
	for t in range(from, to):
		var M = S.fighters[SimHorde.seats]
		var w0: float = M.hd.worth
		_press(S, _x() if at.has(t) else SimIntent.new())
		if M.hd.worth < w0:
			took.append(w0 - M.hd.worth)
			when.append(t)
		M.x = x   # reeling with no end, where it stood
		M.y = y
		M.vx = 0.0
		M.vy = 0.0
		M.hd.phase = 5
		M.hd.t = S.tick + 100000
	return [took, when]


## The flurry's ticks are counted between the presses (Game Design's rulings 2026-12-11 section 10): X every 15 ticks at a grunt 2, 3, 8 and 15 body
## heights off (a lunge, then beside it) never counts half, with the grab and charges values and without; X every 10 always does after the first.
## The control (DirHorde.flurryLandingForTests, the rule as it was: between the landings) halves the steady pad's second light at every distance.
## At 15 body heights two of the masher's presses fall inside one lunge, and the second takes the first one's place: both gaps still count.
func _t23pace() -> void:
	var half: float = float(SimHorde.data().blow.flurry.worth)
	var bad: Array = []
	var mash: Array = []
	var old: Array = []
	var first: Array = []
	for gc in [0, 1]:
		DirInterrupt.setGrabChargeForce(gc)
		_own()
		for kind in [2, 3]:
			for d in [2.0, 3.0, 8.0, 15.0]:
				var tag: String = "%s, %.0f bh, grab and charges %s" % ["bruiser" if kind == 2 else "speedster", d, "on" if gc == 1 else "off"]
				var st: Array = _pace(d, kind, [0, 15, 30, 45, 60], 75)
				if st[0] != [1.0, 1.0, 1.0, 1.0, 1.0]:
					bad.append("%s: %s" % [tag, str(st)])
				if kind == 2:
					first.append(st[1][0] if not (st[1] as Array).is_empty() else -1)
				var ms: Array = _pace(d, kind, [0, 10, 20, 30, 40, 50], 65)
				if (ms[0] as Array).size() < 4 or ms[0][0] != 1.0 or (ms[0] as Array).slice(1).any(func(v): return v != half):
					mash.append("%s: %s" % [tag, str(ms)])
				DirHorde.flurryLandingForTests = true
				var was: Array = _pace(d, kind, [0, 15, 30, 45, 60], 75)
				DirHorde.flurryLandingForTests = false
				if (was[0] as Array).size() < 2 or was[0][1] != half:
					old.append("%s: %s" % [tag, str(was)])
	DirInterrupt.setGrabChargeForce(-1)
	_own()
	ok(bad.is_empty(), "T23 a steady pace: X every 15 ticks at a bruiser and a speedster 2, 3, 8 and 15 bh off, grab and charges off and on: every light whole, the lunge's and the ones beside it (the first lands %s ticks after its press) %s" % [str(first), "; ".join(PackedStringArray(bad))])
	ok(mash.is_empty(), "T23 a mash: X every 10 ticks, the same 16 scenes: the first light whole and every one after it %s, the press kept during the lunge too %s" % [str(half), "; ".join(PackedStringArray(mash))])
	ok(old.is_empty(), "T23 the control: counted between the landings (the rule as it was), the steady pace's second light counts %s in all 16 %s" % [str(half), "; ".join(PackedStringArray(old))])


## A press kept during the lunge counts from when it was pressed: 12 ticks after the first, half; 13, whole, though both land 2 ticks after it.
func _t23kept() -> void:
	var half: float = float(SimHorde.data().blow.flurry.worth)
	var a: Array = _pace(8.0, 2, [0, 12], 40)
	var b: Array = _pace(8.0, 2, [0, 13], 40)
	ok(a[0] == [1.0, half] and b[0] == [1.0, 1.0] and a[1] == b[1] and int(a[1][0]) > 13, "T23 a press kept during a lunge from 8 bh: 12 ticks after the first %s, 13 ticks after %s; both landed on the same ticks %s" % [str(a[0]), str(b[0]), str(a[1])])


## The shown list and a seat's press ticks keep their own slots. The list is the first seat's, the seat that presses here, and the flurry keeps
## that seat's press ticks: with the lens and the tips on and every bit of the list set, two lights 12 ticks apart from 8 bh count and land as
## with the list off (T23's kept press), and every bit stays set. At the list's first place (T_SHOWN 14) the two shared slots 16 to 19.
func _t23shown() -> void:
	var half: float = float(SimHorde.data().blow.flurry.worth)
	_showOff(true)
	var a: Array = _pace(8.0, 2, [0, 12], 40)
	DirSwing.setTipForce(1)
	DirSwing.setLensForce(1)
	var S := _stage([[8.0, 0.0, 2]], 1.0)
	S.fighters[SimHorde.seats].hd.worth = 100.0
	var every: Array = range(DirHorde.SHOWN_SLOTS * 31)
	for id in every:
		DirHorde.setShown(S, id)
	DirHorde.setLensLast(S, every)
	var b: Array = _paceOn(S, S.fighters[SimHorde.seats].x, S.fighters[SimHorde.seats].y, [0, 12], 0, 40)
	var kept: int = 0
	for id in every:
		kept += 1 if DirHorde.shown(S, id) else 0
	SimCore.dispose(S)
	_showOff(false)
	var apart: bool = DirHorde.T_SHOWN >= DirHorde.P_N and DirHorde.T_LENS >= DirHorde.T_SHOWN + DirHorde.SHOWN_SLOTS and DirHorde.T_TN >= DirHorde.T_LENS + DirHorde.SHOWN_SLOTS
	ok(apart and b == a and a[0] == [1.0, half] and kept == every.size(), "T23 apart from the shown list: the list at %d to %d, the lens's at %d to %d, a seat's press ticks below %d; with every bit set and the lens and tips on, two lights 12 ticks apart count %s (list off: %s) and land on %s (off: %s); %d of %d bits stay set" % [DirHorde.T_SHOWN, DirHorde.T_SHOWN + DirHorde.SHOWN_SLOTS - 1, DirHorde.T_LENS, DirHorde.T_LENS + DirHorde.SHOWN_SLOTS - 1, DirHorde.P_N, str(b[0]), str(a[0]), str(b[1]), str(a[1]), kept, every.size()])


## A rollback into the middle of a lunge, a press kept behind it, keeps both presses' ticks: the steady pace from 15 bh, taken back to tick 22 (after
## its second press, before its first light lands), plays the same lights and the same hash again. The control: the four ticks wiped after the
## restore, the second light counts half.
func _t23roll() -> void:
	var half: float = float(SimHorde.data().blow.flurry.worth)
	var S := _stage([[15.0, 0.0, 2]], 1.0)
	S.fighters[SimHorde.seats].hd.worth = 100.0
	var x: float = S.fighters[SimHorde.seats].x
	var y: float = S.fighters[SimHorde.seats].y
	var at: Array = [0, 15, 30, 45]
	var before: Array = _paceOn(S, x, y, at, 0, 22)
	var snap: NetSnapshot = NetSnapshot.take(S)
	var held: Array = [DirHorde.P_F, DirHorde.P_L, DirHorde.P_KF, DirHorde.P_KL].map(func(q): return DirHorde._tg(S.fighters[0], q))
	var runs: Array = []
	for wipe in [false, false, true]:
		NetSnapshot.restore(S, snap)
		if wipe:
			for q in [DirHorde.P_F, DirHorde.P_L, DirHorde.P_KF, DirHorde.P_KL]:
				DirHorde._fs(S.fighters[0], q, 0, DirHorde.P_N)
		var run: Array = _paceOn(S, x, y, at, 22, 60)
		runs.append([run[0], str(SimHash.stateHash(S).gameplay)])
	SimCore.dispose(S)
	ok((before[0] as Array).is_empty() and held.min() > 0 and int(held[2]) - int(held[0]) == 15 and runs[0] == runs[1] and runs[0][0] == [1.0, 1.0, 1.0, 1.0] and runs[2][0][1] == half,
			"T23 a rollback mid-lunge: the press ticks (%s) come back, and the steady pace plays the same lights %s and one hash (%s, %s); with them wiped the second light counts %s" % [str(held), str(runs[0][0]), runs[0][1], runs[1][1], str(runs[2][0][1])])

## T24: the fold's lean down (Game Design's rulings 2026-12-11 section 8b; horde.json roof.fold leanAboveBh, leanDownBh, floorBh; behind World's
## roof switch). While a seat has a house in roof reach and its chest is more than leanAboveBh above that house's roof, a folded place sits level
## with the seat down to leanDownBh below it, never above it and never lower than floorBh over the roof; the third place keeps its circle; off,
## or with the seat low over the roof, the circle as it was. Seeded with World's pack landing on, QA's hard rows: a fold place set above the
## seat's chest while the lean is on, 0; set lower than floorBh over a roof, 0.
func _t24() -> void:
	print("-- T24: the fold's lean down")
	var fl: Dictionary = SimHorde.data().roof.fold
	var BH: float = DirBands.BH
	var wasFin: int = DirFinish.force
	DirFinish.force = 0   # the circle as it was: with the aimed finish on its middle sinks for a high seat (finish_check's row "high")
	WorldBrunt.setRoof(true)
	var S := _stage([[30.0, 0.0, 1]], 1.0)
	var A = S.fighters[0]
	var p: Dictionary = WorldBrunt.roofStart(S, A.x)
	A.x = float(p.x)
	var c0: Array = []
	var top: float = NAN
	var probe: Array = []
	for up in [16.0, -1.0]:
		var gy: float = WorldTerrain.groundY(S, A.x)
		if up > 0.0:
			A.y = gy + up * BH
			while S.tick % int(fl.everyTicks) != 0:
				S.tick += 1
			DirHorde._roofRead(S)
		else:   # low: the same house, the seat's chest a bh short of leanAboveBh over its roof (the ground under the seat can stand above the house's)
			var hb = S.buildings[absi(int(probe[0].n)) - 1]
			A.y = WorldStructures.baseY(S, hb) + WorldStructures.curH(hb) + (float(fl.leanAboveBh) - 1.0) * BH - SimShots.chest
		var n: int = DirHorde._tg(A, DirHorde.T_RNEAR)
		var t: float = DirHorde._leanRoof(S, A)
		var ys: Array = []
		var free: Array = []
		for j in range(24):
			var ph: float = 2.0 * SimMathx.PI * float(j) / 24.0
			ys.append(DirHorde._circleY(S, A, true, ph) - A.y)
			free.append(DirHorde._circleY(S, A, false, ph) - A.y)
		var b = S.buildings[absi(n) - 1] if n != 0 else null
		probe.append({"up": up, "n": n, "lean": not is_nan(t), "top": (WorldStructures.baseY(S, b) + WorldStructures.curH(b)) if b != null else NAN, "ys": ys, "free": free, "y": A.y})
	# the floor: the lean asked of a seat 4 bh over the roof (leanAboveBh 0 in memory), so leanDownBh below would cross floorBh
	var keepAbove: float = float(fl.leanAboveBh)
	fl.leanAboveBh = 0.0
	var tp: float = float(probe[0].top)
	DirHorde._ts(A, DirHorde.T_RNEAR, int(probe[0].n))   # the high read's house (the low read found another, its roof above the seat)
	A.y = tp + 4.0 * BH
	var fy: Array = []
	for j in range(24):
		fy.append(DirHorde._circleY(S, A, true, 2.0 * SimMathx.PI * float(j) / 24.0))
	fl.leanAboveBh = keepAbove
	SimCore.dispose(S)
	var hi: Dictionary = probe[0]
	var lo: Dictionary = probe[1]
	ok(hi.n != 0 and hi.lean and (hi.ys as Array).max() <= 1e-6 and (hi.ys as Array).min() >= -float(fl.leanDownBh) * BH - 1e-6 and (hi.ys as Array).min() < -float(fl.leanDownBh) * BH + 1.0,
			"T24 high: a seat 16 bh over the start town (its nearest house's roof %.1f bh below its chest) leans its folded places level with it down to %.1f bh below (from %.2f to %.2f bh), never above" % [(hi.y + SimShots.chest - hi.top) / BH, float(fl.leanDownBh), (hi.ys as Array).min() / BH, (hi.ys as Array).max() / BH])
	ok((hi.free as Array).max() > 1.0 * BH and (hi.free as Array).min() < -1.0 * BH, "T24 the third place keeps its circle: %.2f to %.2f bh about the seat" % [(hi.free as Array).min() / BH, (hi.free as Array).max() / BH])
	ok(not lo.lean and (lo.ys as Array).max() > 1.0 * BH, "T24 low: over the same house with its chest %.1f bh over the roof (not over %s): no lean, the folded places circle as before (up to %.2f bh above)" % [(lo.y + SimShots.chest - lo.top) / BH if not is_nan(lo.top) else -1.0, str(fl.leanAboveBh), (lo.ys as Array).max() / BH])
	ok(fy.min() >= tp + float(fl.floorBh) * BH - 1e-6 and fy.max() <= tp + 4.0 * BH + 1e-6, "T24 the floor: a seat 4 bh over the roof, the lean asked: its folded places sit from %.2f to %.2f bh over the roof, never under %s" % [(fy.min() - tp) / BH, (fy.max() - tp) / BH, str(fl.floorBh)])
	# off: the circle as it was
	WorldBrunt.setRoof(false)
	var S2 := _stage([[30.0, 0.0, 1]], 1.0)
	var A2 = S2.fighters[0]
	var same: bool = true
	for j in range(24):
		var ph2: float = 2.0 * SimMathx.PI * float(j) / 24.0
		same = same and absf(DirHorde._circleY(S2, A2, true, ph2) - (A2.y + DirHorde._crowdY() * SimDetMath.cos(ph2))) < 1e-9
	SimCore.dispose(S2)
	ok(same, "T24 off: with World's switch off the folded places' circle is the circle as it was")
	DirFinish.force = wasFin
	# seeded: World's pack landing and the roof on, the game's start by the town; an X X B pad: every folded place's set height, each tick
	WorldBrunt.setRoof(true)
	WorldBrunt.setPackLand(true)
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}, true)
	var S3 := SimCore.createSim()
	SimCore.newMatch(S3, 33, {"p1": false, "p2": true}, su)
	var r := {"leanTicks": 0, "above": 0, "floor": 0, "set": 0, "near": 0, "sum": 0.0}
	for t in range(5400):
		S3.fighters[0].hp = S3.fighters[0].maxhp
		SimCore.step(S3, [_qmasher(S3, 0, t, 12, 1, "XXB"), null, null, null, null])
		S3.out.fx.clear()
		S3.out.feed.clear()
		var P = S3.fighters[0]
		var tp3: float = DirHorde._leanRoof(S3, P)
		if not is_nan(tp3):
			r.leanTicks += 1
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = S3.fighters[k]
			if f.out or f.hd.phase != 2 or S3.horde.mark[k] != 0:
				continue
			var fs: float = DirHorde._foldSide(S3, P, k)
			if fs == 0.0 or is_nan(tp3):
				continue
			var ph3: float = S3.T * DirHorde.CIRCLE_RATE + 2.0 * SimMathx.PI * float(k - SimHorde.seats) / float(SimHorde.places)
			var y: float = DirHorde._circleY(S3, P, true, ph3)
			r.set += 1
			if y > P.y + 1e-6:
				r.above += 1
			if y < tp3 + float(fl.floorBh) * BH - 1e-6:
				r.floor += 1
			r.sum += (f.y - P.y) / BH
			if absf(f.y - y) <= 1.0 * BH:
				r.near += 1
		if S3.horde.over != 0:
			break
	SimCore.dispose(S3)
	WorldBrunt.setPackLand(false)
	WorldBrunt.setRoof(false)
	ok(r.set > 0 and r.above == 0 and r.floor == 0, "T24 seeded hard rows (pack landing on, seed 33): %d folded places set while the lean was on (%d ticks of it); set above the seat's chest %d, set under %s bh over the roof %d (both 0); they sat %.2f bh from the seat on average, %d within 1 bh of where they were set" % [r.set, r.leanTicks, r.above, str(fl.floorBh), r.floor, float(r.sum) / maxf(1.0, float(r.set)), r.near])

## The hold's integers: with it off, a press sizes the seat's block to the kept target's (T_N), so a kept-target match's hash is as it was; on,
## to T_HN.
func _t16state() -> void:
	var b: int = DirHorde._tb()
	var n: Array = []
	_showOff(true)
	for c in [[false, false], [true, false], [false, true], [true, true]]:
		_tOn(true)
		_hOn(c[0])
		WorldBrunt.setRoof(c[1])   # (the roof send's integers follow the hold's: with it on the block holds them too; the flurry's follow those, off here)
		SimHorde.data().blow.flurry.enabled = false
		var T := _stage([[1.0, 0.0, 1]], 1.0)
		_press(T, _x())
		n.append(T.fighters[0].act.dirI.size() - b)
		SimCore.dispose(T)
	_showOff(false)
	_own()
	ok(n == [DirHorde.T_N, DirHorde.T_HN, DirHorde.T_RN, DirHorde.T_RN], "T16 state: a press sizes the seat's block to %d with the hold off (the kept target's) and %d with it on; to %d and %d with the roof send on" % n)


func _init() -> void:
	var run: Array = SECTIONS
	for a in OS.get_cmdline_user_args():
		if a == "--trial":
			trial = true
		elif a.begins_with("--only="):
			run = Array(a.get_slice("=", 1).split(","))
		elif a == "--t30-narrow":
			t30Narrow = true
		elif a.begins_with("--t30seeds="):
			var span: PackedStringArray = a.get_slice("=", 1).split("-")
			t30Seeds = range(int(span[0]), int(span[span.size() - 1]) + 1)
		elif a.begins_with("--t30sum="):
			t30Sum = Array(a.get_slice("=", 1).split(","))
	if not t30Sum.is_empty():   # reads files alone: no match, no data
		_t30Sum(t30Sum)
		print("HORDE: %d check(s), %d failed" % [checks, fails])
		quit(1 if fails > 0 else 0)
		return
	if not t30Seeds.is_empty():
		run = ["t30"]
	_ownRead()
	if trial:
		_trialState()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--downline="):
			_downLine(Array(a.get_slice("=", 1).split(",")))
			print("HORDE: %d check(s), %d failed" % [checks, fails])
			quit(1 if fails > 0 else 0)
			return
		if a.begins_with("--t30view="):
			if OS.get_cmdline_user_args().has("--tips-lens"):
				DirSwing.setTipForce(1)
				DirSwing.setLensForce(1)
			var t0: int = Time.get_ticks_msec()
			var j42: Array = [0, 0, 0, 0, 0, 0]   # section 4.2, the swing on: rests, could show, did; an unshown there, picked one; rests ending with one in the lens
			var blind: Array = []
			var size: String = "small"   # --t30size=<size>: the planet the view reads (Game Design's count on the small planet; section 9 of 12-18 reads medium)
			for b in OS.get_cmdline_user_args():
				if b.begins_with("--t30size="):
					size = b.get_slice("=", 1)
			print("T30VIEW on the %s planet" % size)
			for sd in Array(a.get_slice("=", 1).split(",")):
				_own()
				var rc: Dictionary = SimHorde.data().rest.swing
				for on in [true, false]:
					rc["enabled"] = on
					var r: Dictionary = _t30run(int(sd), {"planetSize": size, "aiLevel": "medium"}, 99)
					var vr: Dictionary = _viewRead(r)
					var vw: Array = []
					for v in r.views:
						vw.append("%s%d" % [String(v[1]).substr(0, 1), (v[2] as Array).size()])
					print("T30VIEW %s %s rests %d swings %d new %d distinct %d waves %d newWaves %d len %.2f tips %d views %s" % [sd, "on" if on else "off", int(r.rests), int(vr.swings), int(vr.newSwings), int(vr.distinct), int(vr.waves), int(vr.newWaves), float(r.len) / 3600.0, int(r.get("tips", 0)), " ".join(PackedStringArray(vw))])
					if on and not (r.lens as Array).is_empty():
						var c42: Array = [0, 0, 0, 0, 0, 0]
						for ln in r.lens:
							var end: Array = ln.end if ln.end != null else []
							c42[0] += 1
							c42[5] += 1 if not end.is_empty() else 0
							if not (ln.could as Array).is_empty():
								c42[1] += 1
								c42[2] += 1 if not end.is_empty() else 0
							if not (ln.un as Array).is_empty():
								c42[3] += 1
								var got: bool = false
								for id in ln.un:
									got = got or end.has(int(id))
								c42[4] += 1 if got else 0
						for i in range(6):
							j42[i] += int(c42[i])
						if int(c42[1]) == 0:
							blind.append(sd)
						print("T30LENS %s rests %d could %d did %d unshown %d picked %d ended-in-lens %d %s" % [sd, int(c42[0]), int(c42[1]), int(c42[2]), int(c42[3]), int(c42[4]), int(c42[5]), str((r.lens as Array).map(func(x): return [x.could, x.un, x.end]))])
			if int(j42[0]) > 0:
				# Game Design, rulings-2026-12-15.md section 9.1: of the rests with an unshown landmark in reach, at least 4 in 5 pick it, judged once
				# the batch holds 10 such rests (fewer is too few: add seeds). Reported, not judged: section 4.2's first line (of the rests where some
				# size could end with any landmark in the lens, how many do; section 8.2's lever passes a shown one by), the share of all rests ending
				# with one in the lens, and the seeds with nothing in sight. Section 9.2's bar for Orb's copy: at least 1 rest in 5 has an unshown
				# landmark in reach, read on Orb's state's 8 seeds (printed, for the EP and Game Design).
				var enough: bool = int(j42[3]) >= 10
				var a2: bool = int(j42[4]) * 5 >= int(j42[3]) * 4
				print("T30JUDGE 4.2 %s: %d of %d rests with an unshown one in reach end with one of those in the lens (4 in 5: %d)" % [("PASS" if a2 else "FAIL") if enough else "NOT JUDGED (under 10 such rests: add seeds)", int(j42[4]), int(j42[3]), (int(j42[3]) * 4 + 4) / 5])
				print("T30JUDGE 9.2 bar %s: %d of %d rests have an unshown landmark in reach (1 in 5: %d)" % ["MET" if int(j42[3]) * 5 >= int(j42[0]) else "UNDER", int(j42[3]), int(j42[0]), (int(j42[0]) + 4) / 5])
				print("T30JUDGE reported: %d of %d rests where a size could show any landmark end with one in the lens (section 4.2's first line)" % [int(j42[2]), int(j42[1])])
				print("T30JUDGE reported: %d of %d rests end with a landmark in the lens; seeds with nothing a size could show: %s" % [int(j42[5]), int(j42[0]), str(blind)])
			print("T30VIEW took %d s" % ((Time.get_ticks_msec() - t0) / 1000))
			quit(0)
			return
	for nm in run:
		if not SECTIONS.has(String(nm)):
			ok(false, "--only: no section %s" % String(nm))
			continue
		_own()   # every section starts from the data's own switches, whatever the one before it set
		DirFinish.force = 0 if PRE_FINISH.has(String(nm)) else -1
		DirHorde.setSpoilsForce(0 if PRE_SPOILS.has(String(nm)) else -1)
		_npOff(PRE_NP.has(String(nm)))   # (a section written before NP: its rows test other features, with NP's switches off; any other, the data's)
		call("_" + String(nm))
	print("HORDE: %d check(s), %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


## T25 (Game Design, rulings-2026-12-14.md sections 1 and 4, the follow-up to the calm circling): with play.farFlatOut on, a circling body
## beyond play.farBh (19 bh, past the lunge's reach) of its mark pushes full (flat out), and one inside it pushes its speedMul (12 bh: past
## seenBh, inside farBh); off, its speedMul at both.
func _t25() -> void:
	var got: Array = []
	for on in [true, false]:
		SimHorde.data().play["farFlatOut"] = on
		var S: SimState = _stage([[25.0, 0.0, 1], [12.0, 0.0, 1]])
		var row: Array = []
		for n in range(2):
			var f = S.fighters[SimHorde.seats + n]
			f.hd.phase = 2
			f.hd.ready = S.tick + 100000
			var i := SimIntent.new()
			DirHorde.aiInput(S, f, i)
			row.append(snappedf(maxf(absf(i.mx), absf(i.my)), 0.01))
			row.append(f.hd.phase)
		got.append(row)
		SimCore.dispose(S)
	var sm: float = snappedf(float(SimHorde.packCfg(1).speedMul), 0.01)
	var S2: SimState = _stage([])
	var reachBh: float = DirHorde.lungeReach(S2) / BHU
	SimCore.dispose(S2)
	ok(float(SimHorde.data().play.farBh) > reachBh and got[0][0] == 1.0 and got[0][2] == sm and got[1][0] == sm and got[1][2] == sm and got[0][1] == 2 and got[0][3] == 2 and got[1][1] == 2 and got[1][3] == 2,
		"T25 farFlatOut: on, a circling fodder 25 bh from its mark pushes %.2f (flat out, 1) and one 12 bh out %.2f (its speedMul %.2f; farBh %.1f, the lunge reaches %.1f); off, %.2f and %.2f, its speedMul at both (still circling: %s)" % [float(got[0][0]), float(got[0][2]), sm, float(SimHorde.data().play.farBh), reachBh, float(got[1][0]), float(got[1][2]), str([got[0][1], got[0][3], got[1][1], got[1][3]])])


## T26 (Game Design, rulings-2026-12-14.md section 1; the EP's go of 14 December): with play.entryEaseTicks 8 an entrance from 40 bh flies
## at full speed, then its last steps fall evenly to a stop 4 bh out, the last at most an eighth of full speed; at 0, the straight rush
## as before: every step full but the last, a few ticks sooner.
func _t26() -> void:
	var got: Dictionary = {}
	for E in [8, 0]:
		SimHorde.data().play["entryEaseTicks"] = E
		var S: SimState = _stage([[40.0, 0.0, 1]])
		var A = S.fighters[0]
		var f = S.fighters[SimHorde.seats]
		f.hd.phase = 1
		f.hd.t = 0   # as an arrival leaves it (SimHorde.clearBody)
		DirHorde._enter(S, f, A)
		var steps: Array = []
		var px: float = f.x
		var py: float = f.y
		var n: int = 0
		for _t in range(200):
			SimCore.step(S, [SimIntent.new(), null, null, null, null])
			n += 1
			steps.append(SimDetMath.hypot(SimWrap.sdx(px, f.x), f.y - py))
			px = f.x
			py = f.y
			if f.hd.phase != 1:
				break
		while steps.size() > 0 and float(steps[steps.size() - 1]) < 0.01:
			steps.pop_back()   # (ticks it stood, its place reached)
		got[E] = {"steps": steps, "phase": f.hd.phase, "t": f.hd.t, "out": absf(SimWrap.sdx(A.x, f.x)) / BHU, "ticks": n}
		SimCore.dispose(S)
	var v: float = float(got[0].steps[0])   # full speed: the straight rush's first step
	var on: Array = got[8].steps
	var off: Array = got[0].steps
	var tail: Array = on.slice(maxi(0, on.size() - 8))
	var falls: bool = true
	for k in range(1, tail.size()):
		falls = falls and float(tail[k]) <= float(tail[k - 1]) + 0.5
	var fullOff: bool = true
	for k in range(off.size() - 1):
		fullOff = fullOff and absf(float(off[k]) - v) <= 0.01 * v
	ok(falls and float(on[0]) >= 0.99 * v and float(tail[tail.size() - 1]) <= v / 8.0 + 1.0 and float(tail[0]) < 0.99 * v and on.size() - off.size() >= 2 and on.size() - off.size() <= 6 and int(got[8].t) == 0
		and fullOff and int(got[8].phase) == 2 and int(got[0].phase) == 2 and absf(float(got[8].out) - float(got[0].out)) < 0.05,
		"T26 entryEaseTicks: at 8 the entrance flies at full speed (%.0f a tick) and its last 8 steps fall evenly (%s), the last at most an eighth, arriving %d ticks later than at 0 (its hd.t back to 0: %d), %.2f bh out against %.2f; at 0 every step full but the last (%d steps)" % [v, str(tail.map(func(x): return int(round(x)))), on.size() - off.size(), int(got[8].t), float(got[8].out), float(got[0].out), off.size()])
	# The late clock (a run's own, and its rounding): the eased entrance arrives on its tick whatever the clock reads. Its end, worked out
	# from the clock each tick, once fell a rounding hair past the step's dt on the last tick for every clock from 256 s to 512 s (a run's
	# clock moves by one rounded step there): with its mark drifting a little, the body stood 4 bh out, still arriving, until the clock
	# passed 512 s (three bodies for 3.7 minutes in a Medium mixed run, a wave held up behind them).
	SimHorde.data().play["entryEaseTicks"] = 8
	var stuck: Array = []
	var worst: int = 0
	var clocks: Array = []   # a run's clock as the sim builds it, a tick's dt added at a time (its rounding is the run's own), every 700 ticks to 11.6 minutes
	var acc: float = 0.0
	for k in range(41701):
		if k % 1400 == 300:
			clocks.append(acc)
		acc += SimConst.DT
	for late in clocks:
		var S2: SimState = _stage([[40.0, 0.0, 1]])
		S2.T = late
		var A2 = S2.fighters[0]
		var g = S2.fighters[SimHorde.seats]
		g.hd.phase = 1
		g.hd.t = 0
		DirHorde._enter(S2, g, A2)
		var n2: int = 0
		while n2 < 80 and g.hd.phase == 1:
			A2.x = SimWrap.wrap(A2.x + 0.37)   # its mark never quite still (a player's own drift): its place moves a little every tick
			SimCore.step(S2, [SimIntent.new(), null, null, null, null])
			n2 += 1
		worst = maxi(worst, n2)
		if g.hd.phase == 1:
			stuck.append(snappedf(late, 0.01))
		SimCore.dispose(S2)
	# ... and its last tick alone, on every clock of a run to 11.6 minutes (a tick's dt added at a time): with 0.37 left (its mark's drift
	# after its step) and one tick to go, the end step puts it on its place and the rush is over. The end from the clock to the full step
	# missed it on 16,392 of these clocks (all of 256 s to 512 s, and shorter spans before).
	var S3: SimState = _stage([[6.0, 0.0, 1]])
	var A3 = S3.fighters[0]
	var b = S3.fighters[SimHorde.seats]
	b.hd.phase = 1
	var missed: int = 0
	var firstMiss: float = -1.0
	var clk: float = 0.0
	var nClk: int = 41700
	for _k in range(nClk):
		DirHorde._enter(S3, b, A3)   # a fresh rush at its mark
		var tx: float = SimWrap.wrap(A3.x + b.rush.off)
		b.x = SimWrap.wrap(tx - 0.37)
		b.y = A3.y
		b.hd.t = S3.tick + 1   # its last tick
		S3.T = clk
		DirHorde._easeIn(S3, b)
		S3.T = clk + SimConst.DT   # the sim's own next clock (S.T += dt), then the rush's step
		SimFighter.stepRush(S3, b, SimConst.DT)
		if b.rush != null or absf(SimWrap.sdx(b.x, tx)) > 1.0e-6:
			missed += 1
			if firstMiss < 0.0:
				firstMiss = clk
		b.rush = null
		S3.out.fx.clear()
		clk += SimConst.DT
	SimCore.dispose(S3)
	SimHorde.data().play["entryEaseTicks"] = 0
	ok(missed == 0, "T26 entryEaseTicks, the last tick: on %d clocks of a run (to %.0f s), 0.37 left with one tick to go, the end step puts the body on its place (missed %d, the first at %.2f s)" % [nClk, clk, missed, firstMiss])
	ok(stuck.is_empty() and worst <= int(got[8].ticks) + 1, "T26 entryEaseTicks, the late clock: at 8, %d entrances on a run's own clocks from 5 s to 11.6 minutes each arrive within %d ticks (the longest %d; still arriving after 80: %d, at %s s)" % [clocks.size(), int(got[8].ticks) + 1, worst, stuck.size(), str(stuck.slice(0, 8))])


## T27 (Controls' spec, docs/controls/pending/pile-lunge-rumble/README.md; the EP's go of 15 December): a seat's lunge with a wind-up says
## horde_lunge at the press, its text the gap in whole body heights, so the pad can surge as a Versus close does; a step in says nothing.
## The lunge still sends no "rush" event (views and sounds read that one), and no pack body ever says horde_lunge.
func _t27() -> void:
	print("-- T27: a lunge's close is said at the press (horde_lunge)")
	var S0: SimState = _t7match()
	var reach: float = DirHorde.lungeReach(S0)   # (the data's, as a match reads it)
	SimCore.dispose(S0)
	for bh in [0.9, 2.0, 3.5, 6.0]:
		if bh * BHU < reach:
			_t27one(bh)
	_t27run()


## Seat 0 presses X once at a still body `bh` body heights ahead, through DirHorde._throw as the pad's press does.
func _t27one(bh: float) -> void:
	var tag: String = "T27 at %.1f bh" % bh
	var S: SimState = _t7match()
	var A = S.fighters[0]
	var M = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if M == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				M = S.fighters[k]
		if M != null:
			break
		_t7step(S, 1)
	ok(M != null, "%s: a pack body in the fight" % tag)
	if M == null:
		SimCore.dispose(S)
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].hd.phase == 3:
			DirHorde._spoil(S, S.fighters[k])
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000   # (the check's: no pack blow comes due on the seats, so none spoils the lunge)
	M.hd.phase = 5   # still while the seat presses (reeling, no input)
	M.hd.t = S.tick + 100000
	M.vx = 0.0
	M.vy = 0.0
	M.rush = null
	A.x = SimWrap.wrap(M.x - bh * BHU)
	A.y = M.y
	A.face = 1.0
	A.vx = 0.0
	A.vy = 0.0
	A.state = "free"
	A.rush = null
	A.hd.at = 0
	A.hd.buf = 0
	S.out.fx.clear()
	DirHorde._throw(S, A, 1)
	M = DirBrawl.rivalOf(S, A)
	var mi: int = S.fighters.find(M)
	var d: float = DirBands.dist(A, M)
	var lunge: bool = d > DirHorde._offset() * 1.5
	var said: Array = []
	var startAt: int = -1
	for j in range(S.out.fx.size()):
		var e = S.out.fx[j]
		if e.type == "cue" and String(e.kind) == "horde_lunge":
			said.append([int(e.actor), String(e.text), j])
		elif e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "start" and int(e.actor) == 0:
			startAt = j
	S.out.fx.clear()
	var later: int = 0
	var rush: int = 0
	var hit: bool = false
	for _t in range(60):
		A.hp = A.maxhp
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_lunge":
				later += 1
			elif e.type == "rush" and int(e.actor) == 0:
				rush += 1
			elif e.type == "damage" and int(e.victim) == mi and int(e.attacker) == 0:
				hit = true
		S.out.fx.clear()
		S.out.feed.clear()
		if hit:
			break
	if lunge:
		ok(said.size() == 1 and int(said[0][0]) == 0 and String(said[0][1]) == str(int(d / BHU)) and startAt >= 0 and int(said[0][2]) > startAt,
			"%s: a lunge (%.0f u, past the step in's %.0f): horde_lunge said once at the press, seat 0's, text %s (the gap in whole body heights), after the blow's start (%s)" % [tag, d, DirHorde._offset() * 1.5, str(int(d / BHU)), str(said)])
	else:
		ok(said.is_empty() and startAt >= 0, "%s: a step in (%.0f u, inside %.0f): no horde_lunge (%s), the blow started" % [tag, d, DirHorde._offset() * 1.5, str(said)])
	ok(later == 0 and rush == 0 and hit, "%s: nothing more said as it flies (horde_lunge %d), no rush event (%d), and the blow lands, a hit (%s)" % [tag, later, rush, str(hit)])
	SimCore.dispose(S)


## A minute of the scripted hunter on seat 0 (X, then X, Y and B): every horde_lunge comes with that seat's blow start on the same tick, its gap
## at least 1 bh and inside the lunge's reach; no pack body says it; and no seat sends a rush event.
func _t27run() -> void:
	for mix in ["x", "xyb"]:
		var S: SimState = _t7match()
		var reachBh: int = int(DirHorde.lungeReach(S) / BHU)
		var lunges: int = 0
		var starts: int = 0
		var bad: Array = []
		var pack: int = 0
		var rush: int = 0
		var gaps: Dictionary = {}
		for t in range(3600):
			for s in range(SimHorde.seats):
				S.fighters[s].hp = S.fighters[s].maxhp
			SimCore.step(S, [_hunter(S, 0, t, mix), null if S.fighters[1].ai != null else SimIntent.new(), null, null, null])
			var started: Dictionary = {}
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "start":
					started[int(e.actor)] = true
					if int(e.actor) == 0:
						starts += 1
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_lunge":
					var a: int = int(e.actor)
					if a >= SimHorde.seats:
						pack += 1
						continue
					lunges += 1
					var g: int = int(String(e.text))
					gaps[g] = int(gaps.get(g, 0)) + 1
					if not started.has(a) or g < 1 or g > reachBh:
						bad.append([S.tick, a, String(e.text)])
				elif e.type == "rush" and int(e.actor) >= 0 and int(e.actor) < SimHorde.seats:
					rush += 1
			S.out.fx.clear()
			S.out.feed.clear()
		var ks: Array = gaps.keys()
		ks.sort()
		var hist: Array = ks.map(func(k): return "%d bh %d" % [k, int(gaps[k])])
		ok(lunges > 0 and lunges < starts and bad.is_empty() and pack == 0 and rush == 0,
			"T27 seeded (%s): %d horde_lunge of %d blows started in a minute (the rest step in), each with its blow's start, 1 to %d bh (%s); wrong %s; from the pack %d; rush events from a seat %d" % [mix, lunges, starts, reachBh, ", ".join(hist), str(bad.slice(0, 4)), pack, rush])
		SimCore.dispose(S)


## T28 (Game Design, rulings-2026-12-13.md section 5; the EP's go of 15 December): blows from behind are rare and always warned. With
## play.rear on, a pack wind-up from its mark's rear third (within coneDeg of directly behind the way the mark faces, above and below in front,
## and within bh) takes at least windupTicks and is warned ("behind"); the next from there at that player waits for the level's gap, warning
## to warning and blow to blow, and a body held back circles on. Elsewhere past the back: behindWindupMin and no warning. Off (main's): every
## wind-up past the back is warned and takes behindWindupMin, as before.
func _t28() -> void:
	print("-- T28: blows from the rear third are rare and always warned (play.rear)")
	var rc: Dictionary = SimHorde.data().play.rear
	var lv: String = DirAI.level
	var S: SimState = _t7match()
	var f = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if f == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				f = S.fighters[k]
		if f != null:
			break
		_t7step(S, 1)
	ok(f != null, "T28: a pack body in the fight")
	if f != null:
		for on in [true, false]:
			rc["enabled"] = on
			_t28place(S, f, on)
		rc["enabled"] = true
		_t28gap(S, f)
		for l in ["easy", "medium", "hard"]:
			DirAI.level = l
			var P = DirBrawl.rivalOf(S, f)
			P.hd.ready = 0
			var r: Array = _t28wind(S, f, 3.0, 0.0)
			ok(r[0] and r[2] == "behind" and P.hd.ready - int(f.hd.at) == int(rc.gapTicks[l]) - int(rc.windupTicks),
				"T28 %s: the next from the rear third may be warned %d ticks after this blow lands (the gap %d less the wind-up's %d; got %d)" % [l, int(rc.gapTicks[l]) - int(rc.windupTicks), int(rc.gapTicks[l]), int(rc.windupTicks), P.hd.ready - int(f.hd.at)])
		DirAI.level = lv
		_t28seats(S, f)
	SimCore.dispose(S)
	_t28turns()
	for two in [false, true]:
		_t28run(true, two)
	_t28run(false, false)


## T30 (Game Design, rulings-2026-12-15.md sections 1.1 and 1.3; horde.json rest.swing, off on main): the rest swing. Whole runs alone with the
## hunter, the switch on, the 8 view seeds (Game Design, rulings-2026-12-18.md section 10: 56 swings, not 3 seeds' 21, on which a fair coin
## fails the side line about 1 time in 5): every rest swings once, 45 to 135 degrees, on the player; none before the last fall's flight has
## ended, each at rest 2 s before the next wave; across them no 30 degrees hold more than half the sizes and neither side more than 65%.
## The first three seeds' runs last about as long as with it off (the ground they cross is read, not judged). Off, and with swing motion
## "off": none.
const T30_SEEDS: Array = [7, 11, 23, 3, 5, 13, 17, 19]   # the 8 view seeds (12-18 section 10)
const T30_OFF_SEEDS: Array = [7, 11, 23]   # the off comparison's three


func _t30() -> void:
	print("-- T30: the rest swing (horde.json rest.swing)")
	var rc: Dictionary = SimHorde.data().rest.swing
	var keep: bool = bool(rc.enabled)
	var keptDeg: Array = [rc.minDeg, rc.maxDeg]
	if t30Narrow:
		rc["minDeg"] = 45.0
		rc["maxDeg"] = 60.0
	var wide: bool = not t30Seeds.is_empty()   # the nightly's batch
	var seeds: Array = t30Seeds if wide else T30_SEEDS
	var all: Array = []
	var free: Array = []   # the sizes of the rests that took no unshown landmark (section 8.1)
	var took: Dictionary = {"unshown": 0, "shown": 0, "score": 0}
	var rests: Array = [0, 0]   # of all the matches: rests, and those without a turn for want of room
	var onS: Array = [0, 0, 0]   # cells, biomes, ticks: the off comparison's three seeds, on
	var offS: Array = [0, 0, 0]
	for sd in seeds:
		rc["enabled"] = true
		var r: Dictionary = _t30run(sd, {}, 99)
		if T30_OFF_SEEDS.has(sd):
			onS = [int(onS[0]) + int(r.cells), int(onS[1]) + int(r.biomes), int(onS[2]) + int(r.len)]
		var sizes: Array = []
		var kinds: Array = []   # what each took: u an unshown landmark, s a shown one, t today's score
		var tight: int = (r.noTurn as Array).filter(func(n): return _t30tight(n)).size()   # rests without a turn, and right so
		var once: bool = int(r.rests) > 0 and (r.perRest as Array).all(func(n): return int(n) == 1 or int(n) == 0) and (r.perRest as Array).count(0) == tight
		rests[0] += int(r.rests)
		rests[1] += tight
		for n in r.noTurn:
			print("T30 seed %d, rest %d without a turn, %s: %s" % [sd, int(n.rest), "right" if _t30tight(n) else "NOT right", _t30said(n)])
		for w in r.swings:
			sizes.append(float(w[1]))
			all.append(float(w[1]))
			took[String(w[3])] += 1
			kinds.append({"unshown": "u", "shown": "s", "score": "t"}[String(w[3])])
			if String(w[3]) != "unshown":
				free.append(float(w[1]))
		# the night's matches print a swing still turning at the next wave and count it (at most T30_LATE_MOST of the 96, judged by --t30sum); the 8 view seeds hold it
		var late: Array = (r.bad as Array).filter(func(b): return wide and String(b[0]) == T30_LATE)
		var held: Array = (r.bad as Array).filter(func(b): return not (wide and String(b[0]) == T30_LATE))
		ok(once and sizes.all(func(d): return absf(d) >= 45.0 - 0.01 and absf(d) <= 135.0 + 0.01) and held.is_empty(),
			"T30 seed %d: %d rests, swings in each %s, sizes %s (took %s); none before a flight ended%s, every one on the player (%s)" % [sd, int(r.rests), str(r.perRest), str(sizes.map(func(d): return int(round(d)))), "".join(PackedStringArray(kinds)), " (late ones are counted over the 96)" if wide else " or later than 2 s before the next wave", str(held.slice(0, 3))])
		if wide:
			var lateAt: Array = late.map(func(b): return "%d:%d" % [int(b[1]), int(b[3])])   # the tick the swing was asked, the tick the wave started
			if not late.is_empty():
				print("T30 LATE seed %d: a rest swing still turning when the next wave starts (asked at tick:the wave at tick) %s" % [sd, ", ".join(PackedStringArray(lateAt))])
			var mine: Array = []   # this match's sizes, all and free, for --t30sum
			var mineFree: Array = []
			for w in r.swings:
				mine.append("%.6f" % float(w[1]))
				if String(w[3]) != "unshown":
					mineFree.append("%.6f" % float(w[1]))
			print("T30SUM seed=%d all=%s free=%s late=%s rests=%d tight=%d" % [sd, ",".join(PackedStringArray(mine)), ",".join(PackedStringArray(mineFree)), ",".join(PackedStringArray(lateAt)), int(r.rests), tight])
	if wide:   # a part of the 96: the batch is judged once, over all of them (--t30sum)
		rc["minDeg"] = keptDeg[0]
		rc["maxDeg"] = keptDeg[1]
		rc["enabled"] = keep
		return
	var most: int = _t30most(free)
	var mostAll: int = _t30most(all)
	var right: int = 0
	for d in all:
		right += 1 if float(d) > 0.0 else 0
	var share: float = float(right) / maxf(1.0, float(all.size()))   # over all rests: read, not judged
	var rightFree: int = 0   # the side line over the rests that took no unshown landmark, as the spread (an unshown aim's side follows where the
	for d in free:            # landmarks stand round the start, not the swing's variety)
		rightFree += 1 if float(d) > 0.0 else 0
	var shareFree: float = float(rightFree) / maxf(1.0, float(free.size()))
	# The line is half the free sizes in any 30 degrees. Over 8 seeds that reading turns on the seeds (a true share of 0.47 read red about 1 time
	# in 4: docs/qa/runs/a0bb27b66/two-red-rows.md), so here it is red only beyond what chance gives 1 time in 100 at a true share of a half
	# (_t30cut); the nightly holds 96 matches to the half itself (_t30Sum).
	var cut: int = _t30cut(free.size())
	ok(all.size() > 0 and most < cut and shareFree <= 0.65 and shareFree >= 0.35, "T30 the batch (section 8.1, over the 8 view seeds of 12-18 section 10): %d swings, %d took an unshown landmark; of the other %d (%d kept a shown one, %d today's score), at most %d in any 30 degrees, a share of %.1f%% (half is %d; over 8 seeds red from %d, which chance gives 1 time in 100 at a half) and %d%% one way" % [all.size(), int(took.unshown), free.size(), int(took.shown), int(took.score), most, 100.0 * float(most) / maxf(1.0, float(free.size())), free.size() / 2, cut, int(round(100.0 * shareFree))])
	print("T30 read (not judged): over all %d swings, at most %d in any 30 degrees and %d%% one way; %d took an unshown landmark" % [all.size(), mostAll, int(round(100.0 * share)), int(took.unshown)])
	rc["minDeg"] = keptDeg[0]
	rc["maxDeg"] = keptDeg[1]
	if t30Narrow:   # the control is the batch alone: the rows below are the 8 view seeds' own
		rc["enabled"] = keep
		return
	rc["enabled"] = false
	var offN: int = 0
	for sd in T30_OFF_SEEDS:
		var o: Dictionary = _t30run(sd, {}, 99)
		offN += (o.swings as Array).size()
		offS = [int(offS[0]) + int(o.cells), int(offS[1]) + int(o.biomes), int(offS[2]) + int(o.len)]
	ok(offN == 0 and absf(float(onS[2]) - float(offS[2])) <= 0.05 * float(offS[2]),
		"T30 the three seeds against the switch off: no rest swing off (%d); the runs %.2f min on, %.2f off" % [offN, float(onS[2]) / 3600.0, float(offS[2]) / 3600.0])
	# The ground covered is printed, not judged (Encounter, 17 December). Over eight seeds (7, 11, 23, 3, 5, 13, 17 and 19; Orb's state on
	# 6c35f401c) the swing gave 15 of the globe's 20-degree cells under the player to 13 off, and 25 biomes met to 27; with the rear third's
	# 357 bodies, 13 to 12 and 24 to 27. A run covers 1 to 4 cells and 3 or 4 biomes either way, so these three seeds passing a 1.25 times
	# margin was their luck, not the swing's.
	print("T30 read (not judged): the globe's 20-degree cells under the player %d on, %d off; biomes met %d on, %d off" % [int(onS[0]), int(offS[0]), int(onS[1]), int(offS[1])])
	rc["enabled"] = true
	print("T30 read (not judged): %d of %d rests without a turn for want of room (judged over the night's 96: at most 1 in %d)" % [rests[1], rests[0], T30_TIGHT_MOST])
	# The control: the game is kept from every rest turn (its biggest size under its smallest), in a rest that has room for one. The row above must not let that through.
	rc["maxDeg"] = float(T30_SIZE[0]) - 5.0
	var barred: Dictionary = _t30run(7, {}, 1)
	rc["maxDeg"] = keptDeg[1]
	var none: Array = barred.noTurn
	ok(barred.perRest == [0] and none.size() == 1 and int(none[0].asks) > 0 and not _t30tight(none[0]) and (none[0].other as Dictionary).has("there was room" if barred.walls else "the walls are off, so houses refuse nothing"),
		"T30 the control: a rest without a turn, though there's room for one, isn't let through: %s" % ("no such rest" if none.is_empty() else _t30said(none[0])))
	var still: Dictionary = _t30run(7, {"swing": "off"}, 1)
	ok((still.swings as Array).is_empty() and int(still.rests) >= 1, "T30 swing motion \"off\": no rest swing in the first rest (%d)" % (still.swings as Array).size())
	rc["enabled"] = keep


## What's in the picture behind the fight now (Game Design, rulings-2026-12-15.md section 3.1): the landmarks World sees from the player (WorldLandmarks.inView,
## from the player's height) inside Camera's lens, landmark.viewHalfDeg either side of straight behind, as the landmark swing reads them (DirSwing._landmarks),
## each with its biome: "L<id>" and "B<biome>". Towns, skylines and ranges: land and buildings, never people.
func _viewKeys(S: SimState) -> Array:
	var out: Array = []
	if S.frame == null:
		return out
	var P = S.fighters[0]
	var fr: Dictionary = DirSwing._frame(S, float(P.x))
	var M: Array = fr.M
	var T: Array = fr.T
	var N: Array = fr.N
	var half: float = float(DirSwing.cfg().landmark.viewHalfDeg)
	var Pl = SimField._planet(S.frame.seed, S.frame.gen)
	var ea: float = maxf(0.0, float(P.y))
	for L in DirSwing.reach(S, fr, ea):   # (as every reader of the shown list: section 6.1's cap, and World's picture test)
		var q: Array = L.q
		var phi: float = WorldPlanet.atan2f(float(q[0]) * N[0] + float(q[1]) * N[1] + float(q[2]) * N[2], float(q[0]) * T[0] + float(q[1]) * T[1] + float(q[2]) * T[2]) * 180.0 / SimMathx.PI
		if phi >= 0.0 or absf(phi + 90.0) > half or not DirSwing.showsAfter(S, fr, ea, L, 0.0):
			continue   # in front of the fight (the camera's side), outside the lens, or not in the picture
		out.append("L%d" % int(L.id))
		var bn: String = String(WorldPlanetWorld.BIOME_NAME[WorldField.biome(Pl, float(q[0]), float(q[1]), float(q[2]))])
		if not out.has("B" + bn):
			out.append("B" + bn)
	return out


## The view read of a run (section 3.1): its rest swings that brought a landmark or biome no earlier view held, its distinct landmarks and biomes
## in view, and its waves whose end view holds something their start view didn't. {"swings", "newSwings", "distinct", "waves", "newWaves"}.
func _viewRead(r: Dictionary) -> Dictionary:
	var held: Dictionary = {}
	var out := {"swings": 0, "newSwings": 0, "distinct": 0, "waves": 0, "newWaves": 0}
	var start = null
	var lastEnd: int = -1
	var vs: Array = r.views
	for i in range(vs.size()):
		var v: Array = vs[i]
		var keys: Array = v[2]
		if String(v[1]) == "start":
			var swung: bool = false
			for w in r.swings:
				swung = swung or (lastEnd >= 0 and int(w[0]) >= lastEnd and int(w[0]) <= int(v[0]))   # a rest swing in the rest just ended
			if swung:
				out.swings += 1
				var fresh: bool = false
				for k in keys:
					fresh = fresh or not held.has(k)
				out.newSwings += 1 if fresh else 0
			start = keys
		else:
			if start != null:
				out.waves += 1
				var fresh2: bool = false
				for k in keys:
					fresh2 = fresh2 or not (start as Array).has(k)
				out.newWaves += 1 if fresh2 else 0
				start = null
			lastEnd = int(v[0])
		for k in keys:
			held[k] = true
	out.distinct = held.size()
	return out


## The nightly's batch: the three parts' T30SUM lines added up. Every seed from 1 to 96 once; the free sizes of all of them against half
## itself and the side line; and the matches with a late swing, printed and held under T30_LATE_MOST.
func _t30Sum(files: Array) -> void:
	var seen: Dictionary = {}
	var all: Array = []
	var free: Array = []
	var late: Array = []
	var twice: Array = []
	var rests: Array = [0, 0]
	for f in files:
		for line in FileAccess.get_file_as_string(String(f)).split("\n"):
			var s: String = line.strip_edges()
			if not s.begins_with("T30SUM "):
				continue
			var kv: Dictionary = {}
			for part in s.substr(7).split(" "):
				kv[part.get_slice("=", 0)] = part.get_slice("=", 1)
			var sd: int = int(kv.seed)
			if seen.has(sd):
				twice.append(sd)
				continue
			seen[sd] = true
			rests[0] += int(kv.get("rests", 0))
			rests[1] += int(kv.get("tight", 0))
			for v in String(kv.all).split(",", false):
				all.append(float(v))
			for v in String(kv.free).split(",", false):
				free.append(float(v))
			if String(kv.late) != "":
				late.append([sd, String(kv.late)])
	var missing: Array = range(1, T30_WIDE + 1).filter(func(n): return not seen.has(n))
	ok(missing.is_empty() and twice.is_empty() and seen.size() == T30_WIDE, "T30 the night's matches: %d of seeds 1 to %d read from %d file(s) (missing %s, twice %s)" % [seen.size(), T30_WIDE, files.size(), str(missing.slice(0, 8)), str(twice.slice(0, 8))])
	var most: int = _t30most(free)
	var right: int = 0
	for d in free:
		right += 1 if float(d) > 0.0 else 0
	var share: float = float(right) / maxf(1.0, float(free.size()))
	ok(free.size() > 0 and most * 2 <= free.size() and share <= 0.65 and share >= 0.35, "T30 the batch (section 8.1, over %d matches): %d swings; of the %d that took no unshown landmark at most %d in any 30 degrees, a share of %.1f%% (half, %d: the line) and %d%% one way" % [seen.size(), all.size(), free.size(), most, 100.0 * float(most) / maxf(1.0, float(free.size())), free.size() / 2, int(round(100.0 * share))])
	ok(rests[0] > 0 and rests[1] * T30_TIGHT_MOST <= rests[0], "T30 rests without a turn for want of room: %d of %d (at most 1 in %d)" % [rests[1], rests[0], T30_TIGHT_MOST])
	late.sort_custom(func(a, b): return a[0] < b[0])
	for l in late:
		print("T30 LATE seed %d (asked at tick:the wave at tick) %s" % [l[0], l[1]])
	ok(late.size() <= T30_LATE_MOST, "T30 late swings: %d of %d matches have a rest swing still turning when the next wave starts (at most %d; known, Encounter's to mend after the copy)" % [late.size(), seen.size(), T30_LATE_MOST])


## The least count, of n sizes, that chance reaches 1 time in 100 or less when each falls in the window with a chance of a half.
func _t30cut(n: int) -> int:
	var p: float = pow(0.5, n)   # exactly n
	var tail: float = 0.0
	var k: int = n
	while k >= 0:
		tail += p
		if tail > 0.01:
			return k + 1
		p *= float(k) / float(n - k + 1)
		k -= 1
	return 0


## The most of these sizes within any 30 degrees (by size, either side).
func _t30most(sz: Array) -> int:
	var most: int = 0
	for lo in range(-135, 136):
		var n: int = 0
		for d in sz:
			n += 1 if absf(float(d)) >= float(lo) and absf(float(d)) < float(lo) + 30.0 else 0
		most = maxi(most, n)
	return most


## A run alone with the hunter (the seat kept up), to its end or to `maxRests` rests ended: its rests, each rest's swings, every rest swing as
## [tick, degrees, its end tick, what it took: "unshown" (a lens pick of a landmark not yet shown), "shown" (one already shown), "score"], what broke the rules, the biomes under the player (one read a second), and its length in ticks.
func _t30run(seed: int, more: Dictionary, maxRests: int) -> Dictionary:
	var S: SimState = _horde(seed, false, more)
	var P = S.fighters[0]
	var r := {"rests": 0, "perRest": [], "swings": [], "bad": [], "biomes": 0, "len": 0, "views": [], "lens": [], "noTurn": []}
	var rcs: Dictionary = SimHorde.data().rest.swing
	var openLens = null
	var seen: Dictionary = {}
	var cells: Dictionary = {}
	var restAt: int = -1
	var no: Dictionary = {}   # this rest, while it has no turn (_t30ask)
	var open = null
	for t in range(40000):
		P.hp = P.maxhp
		var left: int = S.horde.rest   # (the rest's clock as this tick's ask reads it)
		SimCore.step(S, [_hunter(S, 0, t, "xyb"), null, null, null, null])
		if t % 60 == 0:
			seen[SimField.biomeAt(S, P.x)] = true
			var M: Array = DirSwing._frame(S, P.x).M
			cells[str(int(floor(rad_to_deg(asin(clampf(float(M[2]), -1.0, 1.0))) / 20.0))) + "," + str(int(floor(rad_to_deg(atan2(float(M[1]), float(M[0]))) / 20.0)))] = true
		for e in S.out.fx:
			if e.type == "cue" and (String(e.kind) == "horde_rest" or String(e.kind) == "horde_wave"):
				r.views.append([S.tick, "end" if String(e.kind) == "horde_rest" else "start", _viewKeys(S)])
			if e.type == "cue" and String(e.kind) == "horde_rest":
				r.rests += 1
				r.perRest.append(0)
				restAt = S.tick
				no = {"rest": int(r.rests), "asks": 0, "tight": 0, "other": {}, "clear": [0.0, 0.0], "x": 0.0, "up": 0.0}
			elif e.type == "cue" and String(e.kind) == "horde_wave" and restAt >= 0:
				for w in r.swings:
					if int(w[0]) >= restAt and (int(w[2]) < 0 or int(w[2]) > S.tick - 120):
						r.bad.append(["not at rest 2 s before the wave", int(w[0]), int(w[2]), S.tick])
				restAt = -1
				if int(r.perRest[r.perRest.size() - 1]) == 0:
					r.noTurn.append(no)
				if int(r.rests) >= maxRests:
					r["len"] = S.horde.t
			elif e.type == "cue" and String(e.kind) == "swing_place" and String(e.source) == "rest":
				if restAt < 0:
					r.bad.append(["outside a rest", S.tick])
				else:
					r.perRest[r.perRest.size() - 1] += 1
				for k in range(SimHorde.seats, S.fighters.size()):
					var b = S.fighters[k]
					if not b.out and (b.state == "launched" or b.rush != null):
						r.bad.append(["a flight going", S.tick, k])
				if absf(SimWrap.sdx(float(e.x), P.x)) > 1.0:
					r.bad.append(["pivot off the player", S.tick, float(e.x), P.x])
				open = [S.tick, float(e.amount), -1, "score"]
				r.swings.append(open)
				if DirSwing.lensOn():
					for pk in DirSwing._lensPicks(S, P, float(e.x), float(rcs.minDeg), float(rcs.maxDeg)):   # the size it took is a pick's, of that landmark
						if String(e.text) == "%s#%d" % [String(pk.kind), int(pk.id)] and absf(float(pk.turn) - float(e.amount)) < 0.01:
							open[3] = "shown" if DirHorde.shown(S, int(pk.id)) else "unshown"
					# section 4.2's record of the rest: what a size from minDeg to the biggest that settles before the wave could have ended with
					# in the lens (the swing's own lens picks and its own cap, read on its tick: the rest's clock has counted that tick down), which
					# of those the run hadn't shown, and (at its end) what the lens holds
					var could: Array = []
					var un: Array = []
					for pk in DirSwing._lensPicks(S, P, float(e.x), float(rcs.minDeg), DirSwing.restMost(int(S.horde.rest) + 1)):
						could.append(int(pk.id))
						if not DirHorde.shown(S, int(pk.id)):
							un.append(int(pk.id))
					openLens = {"could": could, "un": un, "end": null}
					r.lens.append(openLens)
			elif e.type == "cue" and String(e.kind) == "swing_place" and String(e.source) == "tip":
				r["tips"] = int(r.get("tips", 0)) + 1
			elif e.type == "swing_rest" and open != null and int(open[2]) < 0:
				open[2] = S.tick
				if openLens != null:
					var ids: Array = []
					for kk in _viewKeys(S):
						if String(kk).begins_with("L"):
							ids.append(int(String(kk).substr(1)))
					openLens["end"] = ids
					openLens = null
		if restAt >= 0 and left > 0 and int(r.perRest[r.perRest.size() - 1]) == 0:
			_t30ask(S, left, no)
		S.out.fx.clear()
		S.out.feed.clear()
		if S.horde.over != 0 or (int(r.rests) >= maxRests and restAt < 0 and int(r.len) > 0):
			break
	if int(r.len) == 0:
		r["len"] = S.horde.t
	if (r.views as Array).size() > 0 and String(r.views[r.views.size() - 1][1]) == "start":
		r.views.append([S.tick, "end", _viewKeys(S)])   # the last wave's end: the run's
	for w in r.swings:
		if int(w[2]) < 0:
			r.bad.append(["never came to rest", int(w[0])])
	r["biomes"] = seen.size()
	r["cells"] = cells.size()
	r["walls"] = S.wallsOn
	SimCore.dispose(S)
	return r


## One ask of a rest that has no turn yet, measured here and not taken from the game's word (the Executive Producer, 28 December: no turn is right only when neither side has room for the smallest
## one). A tick on which the game doesn't ask, a body still flying, a turn still running or a beam out, and too little time left aren't settled asks. Whatever else stands in the way, room for a turn among it, is an "other".
func _t30ask(S: SimState, left: int, no: Dictionary) -> void:
	var gone: int = int(SimHorde.data().rest.ticks) - left   # how long the rest has run
	if S.wallsOn and gone % maxi(1, int(DirWalls.cfg().get("restEveryTicks", 1))) != 0:
		return
	for k in range(SimHorde.seats, S.fighters.size()):
		var b = S.fighters[k]
		if not b.out and (b.state == "launched" or b.rush != null):
			return
	if S.swing.active or S.beams.size() > 0:
		return
	var rcs: Dictionary = SimHorde.data().rest.swing
	var kept = rcs.maxDeg
	rcs["maxDeg"] = T30_SIZE[1]
	var most: float = DirSwing.restMost(left)
	rcs["maxDeg"] = kept
	if most < float(T30_SIZE[0]):
		return
	var P = S.fighters[0]
	no.asks += 1
	var why: String = ""
	if not S.wallsOn:
		why = "the walls are off, so houses refuse nothing"
	elif DirSwing.restRule(S) != "":
		why = "a rule: " + DirSwing.restRule(S)
	elif DirSwing._g(S, DirSwing.W_LAST) - 1 >= DirBrawl._now(S) - gone:
		why = "another big turn ran in this rest"
	elif DirSwing._pointSlow(S, 0):
		why = "the player too fast to turn under"
	else:
		var a: float = SimSwing.clearAngle(S, P.x, float(T30_SIZE[1]), 1.0)
		var b: float = SimSwing.clearAngle(S, P.x, float(T30_SIZE[1]), -1.0)
		no.clear = [maxf(float(no.clear[0]), a), maxf(float(no.clear[1]), b)]
		if maxf(a, b) >= float(T30_SIZE[0]):
			why = "there was room"
	no.x = P.x
	no.up = (P.y - WorldTerrain.groundY(S, P.x)) / DirBands.BH
	if why == "":
		no.tight += 1
	else:
		no.other[why] = int(no.other.get(why, 0)) + 1


## A rest without a turn is right: it asked at least once with everything settled, and neither side had room for the smallest turn at any of those asks.
func _t30tight(no: Dictionary) -> bool:
	return int(no.asks) > 0 and int(no.tight) == int(no.asks)


func _t30said(no: Dictionary) -> String:
	return "%d settled asks, neither side with room for %d degrees at %d of them%s; at most %d and %d degrees clear; the player %.0f along, %.1f bh over the ground" % [int(no.asks), int(T30_SIZE[0]), int(no.tight),
		"" if (no.other as Dictionary).is_empty() else ", else %s" % str(no.other), int(no.clear[0]), int(no.clear[1]), float(no.x), float(no.up)]


## T29 (Game Design, rulings-2026-12-13.md section 5, 15 December): (1) the eight waves hold 357 bodies alone, for everyone; (2) judged on
## arrival, with play.rear on: on the tick a pack blow lands, a swing that wasn't warned whose body is in its mark's rear third then (by the
## way the mark faces on that tick) is thrown and misses. It touches nothing, says horde_pack "miss" with the reason "rear", and the body hangs
## open as after any miss. A warned blow, and a blow from anywhere else, lands as before; off (main's), every blow lands as before.
func _t29() -> void:
	print("-- T29: the waves' fodder, and the rear third judged on arrival (play.rear)")
	var tot: int = 0
	for w in SimHorde.data().waves:
		tot += int(w.fodder) + int(w.bruiser) + int(w.speedster)
	ok(tot == 357, "T29: the eight waves hold %d bodies alone (357: three more fodder in each of waves 2 to 7, five more in wave 8)" % tot)
	var rc: Dictionary = SimHorde.data().play.rear
	var S: SimState = _t7match()
	var f = null
	for _t in range(900):
		for k in range(SimHorde.seats, S.fighters.size()):
			if f == null and not S.fighters[k].out and S.fighters[k].hd.phase == 2:
				f = S.fighters[k]
		if f != null:
			break
		_t7step(S, 1)
	ok(f != null, "T29: a pack body in the fight")
	if f != null:
		var open: int = int(SimHorde.data().play.openTicks)
		# [what, on, wound up at (degrees from directly behind), lands at, the mark turned before it lands, guarding, the cue's word, its reason, touches]
		for c in [["wound up in front, landing straight behind", true, 180.0, 0.0, false, false, "miss", "rear", false],
				["... the mark turned to face it, so it lands in the back", true, 180.0, 180.0, true, false, "miss", "rear", false],
				["... landing straight behind on a guard", true, 180.0, 0.0, false, true, "miss", "rear", false],
				["... landing straight behind, the switch off", false, 180.0, 0.0, false, false, "hit", "", true],
				["... on a guard, the switch off", false, 180.0, 0.0, false, true, "guarded", "", true],
				["warned from the rear third, landing there", true, 0.0, 0.0, false, false, "hit", "", true],
				["wound up in front, landing in front", true, 180.0, 180.0, false, false, "hit", "", true],
				["wound up in front, landing 70 degrees up behind (past the back, out of the third)", true, 180.0, 70.0, false, false, "hit", "", true]]:
			rc["enabled"] = bool(c[1])
			var r: Dictionary = _t29land(S, f, float(c[2]), float(c[3]), bool(c[4]), bool(c[5]))
			var hangs: bool = int(r.phase) == 4 and int(r.open) == open
			ok(bool(r.wound) and String(r.text) == String(c[6]) and String(r.reason) == String(c[7]) and (bool(r.touched) == bool(c[8])) and (bool(c[8]) or hangs),
				"T29 %s, %s: \"%s\" (want \"%s\"), reason \"%s\", the seat touched %s (its body %.1f lost, %d taken); the body open %s for %d ticks (warned \"%s\")" % ["on" if c[1] else "off", String(c[0]), String(r.text), String(c[6]), String(r.reason), str(r.touched), float(r.lost), int(r.taken), str(int(r.phase) == 4), int(r.open), String(r.src)])
	SimCore.dispose(S)
	for on in [true, false]:
		_t29run(on)


## The body free and in the fight, 1 bh from its mark at `wDeg` degrees from directly behind it (the mark facing right), every lane free; its own
## input once: it winds up. Then, on the tick it lands, at `lDeg` (the mark facing right again, or turned to face left with `turn`, the body
## left where it was), guarding or not: DirHorde._strike. What it said and did to the seat; the seat and the body are put back.
func _t29land(S: SimState, f, wDeg: float, lDeg: float, turn: bool, guard: bool) -> Dictionary:
	var P = DirBrawl.rivalOf(S, f)
	SimHorde.clearBody(f.hd)
	f.hd.kind = maxi(1, f.hd.kind)
	f.hd.phase = 2
	f.hd.ready = 0
	P.face = 1.0
	P.hd.due = -100000
	P.hd.ready = 0
	P.act.guardSince = -1
	P.act.dodgeTick = -100000
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = 0
	_t29at(f, P, wDeg)
	S.out.fx.clear()
	DirHorde.aiInput(S, f, SimIntent.new())
	var r := {"wound": f.hd.phase == 3, "src": "-", "text": "", "reason": "", "touched": false, "lost": 0.0, "taken": 0, "phase": -1, "open": -1}
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "horde_wind":
			r["src"] = String(e.source)
	if not bool(r.wound):
		return r
	if turn:
		P.face = -1.0   # he turned to face it: it's in his back now, where it was
	else:
		_t29at(f, P, lDeg)
	if guard:
		P.act.guardSince = S.tick - 30   # held for half a second: past the strong block's window
	var hp0: float = P.hp
	var tk0: int = int(P.hd.taken)
	S.out.fx.clear()
	DirHorde._strike(S, f)
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "horde_pack":
			r["text"] = String(e.text)
			r["reason"] = String(e.reason) if "reason" in e else ""
	S.out.fx.clear()
	r["lost"] = hp0 - P.hp
	r["taken"] = int(P.hd.taken) - tk0
	r["touched"] = String(r.text) == "hit" or String(r.text) == "guarded" or String(r.text) == "blocked"
	r["phase"] = int(f.hd.phase)
	r["open"] = int(f.hd.t) - S.tick
	P.hp = hp0
	P.hd.taken = tk0
	P.act.guardSince = -1
	P.face = 1.0
	if f.hd.phase == 4:
		f.hd.phase = 2
	return r


func _t29at(f, P, deg: float) -> void:
	var a: float = deg * SimMathx.PI / 180.0
	var hx: float = BHU * SimDetMath.cos(a)
	f.x = SimWrap.wrap(P.x - (0.0 if absf(hx) < 0.001 else hx))
	f.y = P.y - BHU * SimDetMath.sin(a)
	f.z = P.z
	f.zT = P.zT


## Three minutes of the hunter (seed 7, one player): no blow touches the seat from its rear third (where the body is, the way the seat faces,
## on the tick it lands) without its warning; on, the misses it makes are counted; off (the control), none is judged a miss (how many unwarned
## blows touch from there off depends on how often the pad turns: printed, not judged).
func _t29run(on: bool) -> void:
	SimHorde.data().play.rear["enabled"] = on
	var S: SimState = _horde(7, false)
	var warned: Dictionary = {}
	var bad: int = 0
	var touched: int = 0
	var misses: int = 0
	for t in range(10800):
		S.fighters[0].hp = S.fighters[0].maxhp
		SimCore.step(S, [_hunter(S, 0, t, "xyb"), null, null, null, null])
		for e in S.out.fx:
			if e.type != "cue":
				continue
			if String(e.kind) == "horde_wind":
				warned[S.fighters[int(e.actor)].get_instance_id()] = String(e.source) == "behind"
			elif String(e.kind) == "horde_pack":
				var tx: String = String(e.text)
				if tx == "miss" and "reason" in e and String(e.reason) == "rear":
					misses += 1
				elif (tx == "hit" or tx == "guarded" or tx == "blocked") and int(e.actor) == 0:
					var b = null
					for k in range(SimHorde.seats, S.fighters.size()):
						if String(S.fighters[k].keys) == String(e.source):
							b = S.fighters[k]
					if b != null:
						touched += 1
						if DirHorde.inRear(b, S.fighters[0]) and not bool(warned.get(b.get_instance_id(), false)):
							bad += 1
		S.out.fx.clear()
		S.out.feed.clear()
	if on:
		ok(bad == 0 and misses > 0 and touched > 0, "T29 run on, alone: no blow touches from the rear third unwarned (%d of %d that touched); %d judged misses on arrival (%.1f a minute)" % [bad, touched, misses, float(misses) / 3.0])
	else:
		ok(misses == 0 and touched > 0, "T29 run off, alone, the control: blows touch (%d) and none is judged a miss (%d); of them unwarned from the rear third, read for the record: %d" % [touched, misses, bad])
	SimCore.dispose(S)


## The body back to free and in the fight, at `bh` body heights from its mark at `deg` degrees from directly behind it (0 behind, 90 above,
## 180 in front), the mark facing right, every lane free and no blow due; then the body's own input, once. [wound up, its wind-up's ticks,
## the warning's source ("-" none), the mark's ready tick after]
func _t28wind(S: SimState, f, bh: float, deg: float, held: Array = []) -> Array:
	var P = DirBrawl.rivalOf(S, f)
	SimHorde.clearBody(f.hd)
	f.hd.kind = maxi(1, f.hd.kind)
	f.hd.phase = 2
	f.hd.ready = 0
	P.face = 1.0
	P.hd.due = -100000
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = 0
	var a: float = deg * SimMathx.PI / 180.0
	var hx: float = bh * BHU * SimDetMath.cos(a)
	f.x = SimWrap.wrap(P.x - (0.0 if absf(hx) < 0.001 else hx))   # (straight above: on the mark's own x, neither side)
	f.y = P.y - bh * BHU * SimDetMath.sin(a)
	f.z = P.z
	f.zT = P.zT
	if not held.is_empty():
		held[0] = DirHorde.rearHeld(S, f)
	S.out.fx.clear()
	DirHorde.aiInput(S, f, SimIntent.new())
	var src: String = "-"
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "horde_wind" and int(e.actor) == S.fighters.find(f):
			src = String(e.source)
	S.out.fx.clear()
	var wound: bool = f.hd.phase == 3
	var wu: int = int(f.hd.at) - S.tick if wound else -1
	if wound:
		DirHorde._spoil(S, f)
		f.hd.at = wu + S.tick   # (kept for the reader: the blow's tick)
	return [wound, wu, src, P.hd.ready]


## Where the body stands: in the rear third (straight behind at 3 bh; 50 degrees up and down) or not (70 up, behind; straight behind at 5 bh;
## straight above; in front). On: the rear third's wind-up is the longer one and warned, and it sets the mark's gap; the rest of the half circle
## keeps behindWindupMin, unwarned. Off: everything past the back warned with behindWindupMin, and no gap.
func _t28place(S: SimState, f, on: bool) -> void:
	var c: Dictionary = SimHorde.packCfg(f.hd.kind)
	var bw: int = int(SimHorde.data().play.behindWindupMin)
	var rw: int = int(SimHorde.data().play.rear.windupTicks)
	var own: int = int(c.blow.windup)
	for p in [["straight behind, 3 bh", 3.0, 0.0, "rear"], ["50 degrees up, 3 bh", 3.0, 50.0, "rear"], ["50 degrees down, 3 bh", 3.0, -50.0, "rear"],
			["70 degrees up, 3 bh", 3.0, 70.0, "back"], ["straight behind, 5 bh", 5.0, 0.0, "back"], ["straight above, 3 bh", 3.0, 90.0, "front"], ["in front, 3 bh", 3.0, 180.0, "front"]]:
		var r: Array = _t28wind(S, f, float(p[1]), float(p[2]))
		var P = DirBrawl.rivalOf(S, f)
		var want: Array
		if p[3] == "rear" and on:
			want = [maxi(own, rw), "behind", int(f.hd.at) + DirHorde.rearGap() - rw]
		elif p[3] == "front":
			want = [own, "", 0]
		else:
			want = [maxi(own, bw), "" if on else "behind", 0]
		ok(r[0] and r[1] == want[0] and r[2] == want[1] and r[3] == want[2],
			"T28 %s, %s: %s: winds up %d ticks (want %d), warning \"%s\" (want \"%s\"), the mark's gap to %d (want %d)" % ["on" if on else "off", p[0], String(p[3]), r[1], want[0], r[2], want[1], r[3] - S.tick if r[3] != 0 else 0, want[2] - S.tick if want[2] != 0 else 0])
		P.hd.ready = 0


## The gap: after a blow from the rear third, another body there is held (it circles on), one out of it (in front, or 70 degrees up) swings
## unwarned, and once the gap is over the rear third swings again, warned.
func _t28gap(S: SimState, f) -> void:
	var r: Array = _t28wind(S, f, 3.0, 0.0)
	var P = DirBrawl.rivalOf(S, f)
	var gate: int = P.hd.ready
	ok(r[0] and r[2] == "behind" and gate > S.tick, "T28 gap: a blow from the rear third sets the mark's gap (the next from there no sooner than tick +%d)" % (gate - S.tick))
	var held: Array = [false]
	r = _t28wind(S, f, 3.0, 0.0, held)
	ok(not r[0] and r[2] == "-" and held[0] and P.hd.ready == gate, "T28 gap: inside it, a body in the rear third doesn't wind up and says nothing; rearHeld reads it (%s)" % str(held[0]))
	r = _t28wind(S, f, 3.0, 180.0, held)
	ok(r[0] and r[2] == "" and not held[0] and P.hd.ready == gate, "T28 gap: inside it, a body in front swings, unwarned, and the gap stands")
	r = _t28wind(S, f, 3.0, 70.0, held)
	ok(r[0] and r[2] == "" and r[1] == maxi(int(SimHorde.packCfg(f.hd.kind).blow.windup), int(SimHorde.data().play.behindWindupMin)) and not held[0] and P.hd.ready == gate,
		"T28 gap: inside it, a body past the back outside the rear third (70 degrees up) swings with behindWindupMin, unwarned")
	P.hd.ready = S.tick
	r = _t28wind(S, f, 3.0, 0.0, held)
	ok(r[0] and r[2] == "behind" and not held[0] and P.hd.ready > S.tick, "T28 gap: once it's over, the rear third swings again, warned")
	P.hd.ready = 0


## Whose turn it is from behind (rulings-2026-12-13.md section 5, 28 December): three bodies held behind a player who doesn't turn. The one that
## has waited longest swings, then the next; with the same wait the lower slot. The control is the order as it was: the first one asked, every time.
func _t28turns() -> void:
	var lv: String = DirAI.level
	var rc: Dictionary = SimHorde.data().play.rear
	var on: bool = bool(rc.enabled)
	rc["enabled"] = true
	DirAI.level = "hard"   # (the shortest gap: three turns in the fewest ticks)
	var a: Array = _t28three([100, 200, 300], true)
	var b: Array = _t28three([100, 100, 100], true)
	var c: Array = _t28three([100, 200, 300], false)
	rc["enabled"] = on
	DirAI.level = lv
	ok(a[0] == [2, 1, 0], "T28 turns: three held behind a player who doesn't turn, the last place waiting longest: over three turns the longest wait swings first and all three swing (places %s; %s)" % [str(a[0]), a[1]])
	ok(b[0] == [0, 1, 2], "T28 turns: three who have waited equally long swing in the order of their places (places %s; %s)" % [str(b[0]), b[1]])
	ok(c[0] == [0, 0, 0], "T28 turns, the control: asked in the old order it's the same one every time (places %s; %s)" % [str(c[0]), c[1]])


## Three pack bodies kept in the rear third of a seat that never turns, ready since `waits` ticks before the first turn (by place), until three
## have wound up there. [the places that wound up, in order; what the run was]
func _t28three(waits: Array, turns: bool) -> Array:
	var S: SimState = _t7match()
	var P = S.fighters[0]
	var pack: Array = []
	var waited: int = 0
	while waited < 3000:
		pack = []
		for k in range(SimHorde.seats, SimHorde.seats + 3):
			var q = S.fighters[k]
			if not q.out and q.hd.phase >= 2 and q.hd.phase <= 5 and q.rush == null:
				pack.append(q)
		if pack.size() == 3:
			break
		_t7step(S, 1)
		waited += 1
	if pack.size() < 3:
		var where: Array = []
		for k in range(SimHorde.seats, SimHorde.seats + 3):
			where.append("away" if S.fighters[k].out else "phase %d" % S.fighters[k].hd.phase)
		SimCore.dispose(S)
		return [[], "three were never in the fight at once in %d ticks: %s" % [waited, str(where)]]
	for f in pack:   # by hand: free, in the fight, whatever they were at
		var kind: int = f.hd.kind
		var worth: float = f.hd.worth
		if f.hd.phase == 3:
			DirHorde._spoil(S, f)
		SimHorde.clearBody(f.hd)
		f.hd.kind = kind
		f.hd.worth = worth
		f.hd.phase = 2
		f.state = "free"
	DirHorde.turnForTests = turns
	var x0: float = P.x
	var y0: float = WorldTerrain.groundY(S, P.x, P.z) + 20.0 * BHU   # (high over the houses)
	for i in range(3):
		pack[i].hd.ready = S.tick - int(waits[i])
	P.hd.ready = 0
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = 0
	var who: Array = []
	var gaps: Array = []
	var t0: int = S.tick
	var rear: int = 0
	while who.size() < 3 and S.tick - t0 < 4 * int(SimHorde.data().play.rear.gapTicks["hard"]):
		P.x = x0
		P.y = y0
		P.vx = 0.0
		P.vy = 0.0
		P.face = 1.0
		var was: Array = []
		for i in range(3):
			var f = pack[i]
			S.horde.mark[SimHorde.seats + i] = 0   # (all three after the one player, however two players share them)
			was.append(f.hd.phase)
			if f.hd.phase == 2:   # held: 3 body heights behind, one straight, one above, one below
				var a: float = float(i - 1) * 30.0 * SimMathx.PI / 180.0
				f.x = SimWrap.wrap(x0 - 3.0 * BHU * SimDetMath.cos(a))
				f.y = y0 + 3.0 * BHU * SimDetMath.sin(a)
				f.z = P.z
				f.zT = P.zT
				f.vx = 0.0
				f.vy = 0.0
		var gate: int = P.hd.ready
		_t7step(S, 1)
		for i in range(3):
			if was[i] == 2 and pack[i].hd.phase == 3:
				who.append(i)
				gaps.append(S.tick - t0)
				rear += 1 if P.hd.ready > gate else 0
	DirHorde.turnForTests = true
	var said: String = "three in the fight after %d ticks; wound up %s ticks in, %d of them from the rear third" % [waited, str(gaps), rear]
	SimCore.dispose(S)
	return [who if rear == who.size() else [], said]


## Each player has their own gap: a blow from seat 0's rear third holds the next there, and a body behind seat 1 swings at once, warned.
func _t28seats(S: SimState, f) -> void:
	var k: int = S.fighters.find(f)
	var m0: int = S.horde.mark[k]
	S.horde.mark[k] = 0
	S.fighters[0].hd.ready = 0
	S.fighters[1].hd.ready = 0
	var r0: Array = _t28wind(S, f, 3.0, 0.0)
	S.horde.mark[k] = 1
	var r1: Array = _t28wind(S, f, 3.0, 0.0)
	var g0: int = S.fighters[0].hd.ready
	var g1: int = S.fighters[1].hd.ready
	ok(r0[0] and r0[2] == "behind" and g0 > S.tick and r1[0] and r1[2] == "behind" and g1 > S.tick and S.fighters[1].hd.phase == 2,
		"T28 two players: a blow from player 1's rear third holds player 1's next there (to tick +%d), and a body behind player 2 still swings at once, warned (player 2's gap to +%d)" % [g0 - S.tick, g1 - S.tick])
	S.horde.mark[k] = m0
	S.fighters[0].hd.ready = 0
	S.fighters[1].hd.ready = 0


## Three minutes of the hunter (X, Y and B) on each seat played, the seats kept up. Every wind-up is judged where the bodies stood when it began
## (control runs before anything moves): on, a wind-up from the rear third and only one is warned, none lands sooner than windupTicks after its
## warning, and at each player no two are closer than the gap, warning to warning or blow to blow. Off, the control: every wind-up past the
## back is warned, none held.
func _t28run(on: bool, two: bool) -> void:
	SimHorde.data().play.rear["enabled"] = on
	var tag: String = "T28 run %s, %s" % ["on" if on else "off", "two players" if two else "alone"]
	var S: SimState = null
	var n: int = 2 if two else 1
	var rw: int = int(SimHorde.data().play.rear.windupTicks)
	var gap: int = DirHorde.rearGap()
	var swings: Array = [0, 0]
	var warned: Array = [0, 0]
	var waited: Array = [0, 0]
	var last: Array = [[-100000, -100000], [-100000, -100000]]
	var wrong: Array = []
	var short: Array = []
	var close: Array = []
	var holds: Dictionary = {}
	var ticks: int = 21600 if two else 10800
	# Two players: seeds 7 and 8, six minutes each, summed per player. The pack reaches each less, and one run's course alone can leave
	# a player unwarned: with the 357 bodies, seed 7 warns player 2 none in six minutes, and seed 8 six times.
	var seeds: Array = [7, 8] if two else [7]
	var stale: int = 0
	for sd in seeds:
		if S != null:
			SimCore.dispose(S)
		S = _horde(sd, two)
		last = [[-100000, -100000], [-100000, -100000]]
		holds.clear()
		for t in range(ticks):
			for s in range(n):
				S.fighters[s].hp = S.fighters[s].maxhp
			var pre: Dictionary = {}
			for k in range(SimHorde.seats, S.fighters.size()):
				var b = S.fighters[k]
				if b.out or b.hd == null or b.hd.phase != 2:
					continue
				var P = DirBrawl.rivalOf(S, b)
				pre[k] = [DirHorde.inRear(b, P) if on else SimWrap.sdx(b.x, P.x) * P.face > 0.0, S.fighters.find(P)]
				S.tick += 1   # (as control will read it: the step counts the tick first)
				if DirHorde.rearHeld(S, b):
					holds[k] = true
				S.tick -= 1
			SimCore.step(S, [_hunter(S, 0, t, "xyb"), _hunter(S, 1, t, "xyb") if two else null, null, null, null])
			var moved: Dictionary = {}   # GB-019 (Orb's state): a body felled and carried on the tick it wound up has this tick's events under its flight slot
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_carry":
					moved[int(e.actor)] = int(e.text)   # (SimHorde._swap; the cue names the place it left)
			for e in S.out.fx:
				if e.type != "cue" or String(e.kind) != "horde_wind":
					continue
				var k: int = int(moved.get(int(e.actor), int(e.actor)))
				var b = S.fighters[int(e.actor)]
				var w: bool = String(e.source) == "behind"
				if not pre.has(k):
					wrong.append([S.tick, k, "not free before"])
					continue
				var s: int = int(pre[k][1])
				if s >= n:
					continue
				swings[s] += 1
				if holds.has(k):
					waited[s] += 1
					holds.erase(k)
				if w != bool(pre[k][0]):
					wrong.append([S.tick, k, s, w])
				if w:
					warned[s] += 1
					var at: int = int(b.hd.at) if int(b.hd.at) != 0 else int(S.fighters[s].hd.ready) - gap + rw   # (felled the tick it wound up: the blow time its mark's gap was set from)
					if on and int(b.hd.at) != 0 and int(b.hd.at) - S.tick < rw:
						short.append([S.tick, k, int(b.hd.at) - S.tick])
					if on and (S.tick - int(last[s][0]) < gap or at - int(last[s][1]) < gap):
						close.append([S.tick, s, S.tick - int(last[s][0]), at - int(last[s][1])])
					last[s] = [S.tick, at]
			S.out.fx.clear()
			S.out.feed.clear()
		stale += holds.size()
	var mins: float = float(ticks * seeds.size()) / 3600.0
	var per: Array = []
	for s in range(n):
		per.append("player %d: %d swings, %d warned (%.1f a minute), %d waited (%d%%)" % [s + 1, swings[s], warned[s], float(warned[s]) / mins, waited[s], int(round(100.0 * float(waited[s]) / maxf(1.0, float(swings[s]))))])
	ok(wrong.is_empty(), "%s: every wind-up warned if and only if it began %s (%s); wrong %s" % [tag, "in the rear third" if on else "past the back", "; ".join(PackedStringArray(per)), str(wrong.slice(0, 4))])
	if on:
		var used: bool = true   # (alone: warned and held; with two the pack reaches each less, and the gap is each player's own, T28 two players)
		for s in range(n):
			used = used and warned[s] > 0 and (two or waited[s] > 0)
		ok(short.is_empty() and close.is_empty() and used,
			"%s: none sooner than %d ticks after its warning (%s), none closer than the gap of %d at one player, warning to warning or blow to blow (%s); each player warned%s at least once (%s)" % [tag, rw, str(short.slice(0, 4)), gap, str(close.slice(0, 4)), "" if two else " and held", str(used)])
	else:
		var hw: int = 0
		for s in range(n):
			hw += waited[s]
		ok(hw == 0 and stale == 0, "%s: the control: nothing held (%d)" % [tag, hw])
	SimCore.dispose(S)


## T31 (Game Design, rulings-2026-12-15.md sections 2.1, 2.3 and 5): Pile-On's tips (horde.json tip, off on main), called directly on a staged
## small-planet match (DirSwing.atFell). A heavy that fells a pack body tips the course tip.minDeg to tip.maxDeg toward the best town or city in
## sight within tip.windowDeg of straight behind the fight that the run hasn't shown and isn't steered away from; a send at a building off the
## ring toward the building (up to tip.roofDeg); at least tip.minSec apart; a standing partner past the sweep limit refuses it; a duel, nothing.
## Section 7 (17 December): with neither an unshown town or city in reach nor a building send, no tip (7.1); a place the fight stands inside
## the edge of is shown (7.2); and the tip's start eases (tip.easeTicks).
## T31 stages its spots with the sight cap off (tip.sightD 0): it tests where a tip aims, and T33 tests the cap. With the cap measured to a
## place's point and closeD to its edge (7.2), only a place whose radius is under sightD less closeD can be a tip's target, and only near the
## cap's edge: seed 7's small planet has none 35 to 45 degrees off straight behind. It stages with every landmark in reach showing too
## (DirSwing.sightAllForTests): where a town's edge is past closeD, the picture shows little, and T34 tests the picture.
func _t31() -> void:
	var tc: Dictionary = SimHorde.data().tip
	var cap = tc.get("sightD", 0.0)
	tc["sightD"] = 0.0
	DirSwing.sightAllForTests = true   # (T31 tests the tips' turn, gap, ease and wait, with every landmark in reach showing; whether the picture shows one is T34's)
	_t31staged()
	DirSwing.sightAllForTests = false
	tc["sightD"] = cap


func _t31staged() -> void:
	print("-- T31: the tips (horde.json tip) and the shown list")
	var tc: Dictionary = SimHorde.data().tip
	var half: float = float(DirSwing.cfg().landmark.viewHalfDeg)
	var S: SimState = _horde(7, false, {"planetSize": "small", "aiLevel": "medium"})
	var A = S.fighters[0]
	_t31live(S, 400)
	var cs: Array = _t31spot(S, A, 35.0, 45.0)
	ok(not cs.is_empty(), "T31: a spot with an unshown town or city 35 to 45 degrees off straight behind (%s)" % str(cs))
	if cs.is_empty():
		SimCore.dispose(S)
		return
	var id: int = int(cs[1])
	DirSwing.setTipForce(0)
	var r0: Dictionary = _t31tip(S, A, {}, 1000)
	ok(not bool(r0.asked) and r0.cues.is_empty(), "T31 off: a heavy fells a body, the course doesn't tip (%s)" % str(r0.cues))
	DirSwing.setTipForce(1)
	# GD's first row: tips go its way until it's in the lens, then it's marked shown and the tips move on
	var trail: Array = []
	var inAt: int = -1
	for n in range(8):
		var before: float = _t31off(S, A, id)
		var r: Dictionary = _t31tip(S, A, {}, 1000, true)
		trail.append([snappedf(before, 0.1), r.cues, snappedf(_t31off(S, A, id), 0.1)])
		DirSwing._showSample(S)
		DirSwing._showSample(S)
		if DirHorde.shown(S, id):
			inAt = n
			break
	var after: Dictionary = _t31tip(S, A, {}, 1000)
	var moved: bool = after.cues.is_empty() or String(after.aimId) != str(id)
	ok(inAt >= 0 and moved, "T31: an unshown %s %.0f degrees off straight behind: the tips go its way until it's in the lens (%s), it's marked shown after two samples, and the next tip aims elsewhere (%s)" % [String(cs[2]), float(cs[3]), str(trail), str(after.cues)])
	# the same place already shown: passed by
	var cs2: Array = _t31spot(S, A, 35.0, 45.0, id)
	if not cs2.is_empty():
		DirHorde.setShown(S, int(cs2[1]))
		var r2: Dictionary = _t31tip(S, A, {}, 1000)
		ok(String(r2.aimId) != str(int(cs2[1])), "T31: a %s already shown is passed by (aimed at %s)" % [String(cs2[2]), String(r2.aimId)])
	# a one-sample flicker isn't marked
	var fl: Array = _t31spot(S, A, 0.0, half - 1.0)
	if not fl.is_empty():
		DirHorde._setBit(S, DirHorde.T_SHOWN, int(fl[1]), false)
		DirHorde.setLensLast(S, [])
		var inX: float = A.x
		DirSwing._showSample(S)
		var mid: bool = DirHorde.shown(S, int(fl[1]))
		var outX: float = NAN
		for k in range(int(SimConst.W / DirBands.BH)):
			A.x = SimWrap.wrap(inX + float(k) * DirBands.BH)
			var o2: float = _t31off(S, A, int(fl[1]))
			if o2 > half + 5.0:   # out of the lens, or out of sight
				outX = A.x
				break
		DirSwing._showSample(S)   # out of the lens (still in sight)
		var gone: bool = DirHorde.shown(S, int(fl[1]))
		A.x = inX
		DirSwing._showSample(S)   # in again: one sample running
		var back: bool = DirHorde.shown(S, int(fl[1]))
		DirSwing._showSample(S)   # and again: two running
		var two: bool = DirHorde.shown(S, int(fl[1]))
		ok(not is_nan(outX) and not mid and not gone and not back and two, "T31: a %s in the lens, out, in: not marked (%s, %s, %s); in two samples running, marked (%s)" % [String(fl[2]), str(mid), str(gone), str(back), str(two)])
	# at least tip.minSec apart
	var g1: Dictionary = _t31tip(S, A, {}, 60)
	var g2: Dictionary = _t31tip(S, A, {}, int(float(tc.minSec) * 60.0) + 1)
	ok(g1.cues.is_empty() and not bool(g1.asked) and (bool(g2.asked) or g2.cues.is_empty()), "T31: 1 s after a tip, none (%s); %.1f s after, the same rules as ever (%s)" % [str(g1.cues), float(tc.minSec), str(g2.cues)])
	# a send at a building off the ring
	var bf: Array = _t31building(S, A)
	ok(not bf.is_empty(), "T31: a spot with a building off the ring by the seat (%s)" % str(bf))
	if not bf.is_empty():
		# section 2.1's note (17 December): it waits for the sent body's flight to end, then turns; no other send tips meanwhile; the gap counts
		# from the turn (T6 in Orb's state: the body strikes the building with the tips on)
		var rb: Dictionary = _t31tip(S, A, {"brunt": {"b": int(bf[0])}}, 1000)
		var waits: Array = DirHorde.tipWaiting(S)
		var other: Dictionary = _t31tip(S, A, {}, 1000)
		var rl: Dictionary = _t31land(S)
		var wb: float = signf(float(bf[1])) * minf(absf(float(bf[1])), float(tc.roofDeg))
		ok(rb.cues.is_empty() and not bool(rb.asked) and waits.size() == 3 and int(waits[0]) == int(bf[0]) and other.cues.is_empty() and not bool(other.asked)
				and rl.cues.size() == 1 and String(rl.cues[0][0]) == "building" and absf(float(rl.cues[0][1]) - wb) < 0.01 and DirHorde.tipWaiting(S).is_empty(),
			"T31 (section 2.1's note): a send at a building off the ring doesn't turn at the blow (%s) but waits (%s); another send meanwhile, none (%s); at the landing it tips toward it, at most %s deg (%s, want %.2f)" % [str(rb.cues), str(waits), str(other.cues), str(tc.roofDeg), str(rl.cues), wb])
		var turnAt: int = DirSwing._g(S, DirSwing.W_JOLT) - 1
		var nowAt: int = DirBrawl._now(S)
		S.swing.active = false
		S.out.feed.clear()
		DirSwing.atFell(S, A, null, {})
		var held: bool = S.out.feed.any(func(l): return String(l.tag) == "SWING tip" and String(l.sub).contains("since the last"))
		S.out.feed.clear()
		S.out.fx.clear()
		S.swing.active = false
		ok(turnAt == nowAt and held, "T31 (section 2.1's note): tip.minSec counts from that turn (its tick %d, now %d): a send right after it, refused for the gap (%s)" % [turnAt, nowAt, str(held)])
	# the tip's start eases (Orb's rule: camera moves ease; tip.easeTicks): slow first ticks, the rate rising over easeTicks or more, never past the
	# flash governor; at 0, the blow's start (full speed on the blow, the shape the look gate saw)
	var e0: float = float(tc.get("easeTicks", 0))
	var flash: float = float(SimSwing.data().flashRate) / DirData.TICKS_PER_SEC
	var ez: Array = []
	var fb0: String = String(tc.fallback)
	tc["fallback"] = "direction"   # (any tip will do: the shape is measured, not the aim)
	for e in [e0, 0.0]:
		tc["easeTicks"] = e
		ez.append(_t31ease(S, A))
	tc["easeTicks"] = e0
	tc["fallback"] = fb0
	var ea: Dictionary = ez[0]
	var eb: Dictionary = ez[1]
	ok(e0 >= 6.0 and float(ea.size) >= float(tc.minDeg) and float(ea.first) <= 0.1 * float(ea.peak) and int(ea.rise) >= int(e0) - 1 and float(ea.peak) <= flash + 0.000001 and absf(float(ea.turned) - float(ea.size)) < 0.02,
		"T31 ease: easeTicks %d: a %.2f-degree tip turns %.3f the first tick, rises %d ticks to %.3f a tick (the governor %.3f), and turns %.2f in %d ticks (%s)" % [int(e0), float(ea.size), float(ea.first), int(ea.rise), float(ea.peak), flash, float(ea.turned), ea.steps.size(), str(ea.steps)])
	ok(float(eb.size) >= float(tc.minDeg) and float(eb.first) >= 0.8 * float(eb.peak) and int(eb.rise) == 0,
		"T31 ease: easeTicks 0: the blow's start, %.3f the first tick of a %.2f-degree tip (%s)" % [float(eb.first), float(eb.size), str(eb.steps)])
	# section 7.2: a place the fight stands at is shown: nudge.closeD to its edge, so inside a city's edge, past closeD of its point, one sample marks it
	var close: float = float(DirSwing.cfg().nudge.closeD)
	var st: Array = _t31stand(S, A)
	ok(not st.is_empty(), "T31 (section 7.2): a spot inside a town's or city's edge, past closeD %.0f of its point (%s)" % [close, str(st)])
	if not st.is_empty():
		A.x = float(st[0])
		A.y = SimFighter.floorFor(S, A, A.x, A.z) + 200.0
		DirHorde._setBit(S, DirHorde.T_SHOWN, int(st[1]), false)
		DirHorde.setLensLast(S, [])
		DirSwing._showSample(S)
		ok(DirHorde.shown(S, int(st[1])), "T31 (section 7.2): the fight %.0f units inside a %s's edge, %.0f from its point (radius %.0f, closeD %.0f): shown at one sample" % [float(st[5]), String(st[2]), float(st[3]), float(st[4]), close])
	# section 7.1: no unshown town or city in reach and no building send: no tip (the data's fallback none); the switch's "direction" would have tipped
	WorldLandmarks.horizonOverride = 0   # the rows above marked some shown, and on the new planets that was every one the spot search could use: all unshown again
	for L in WorldLandmarks.inView(S, DirSwing._frame(S, float(A.x)).M, 0.0):
		if String(L.kind) == "city" or String(L.kind) == "town":
			DirHorde._setBit(S, DirHorde.T_SHOWN, int(L.id), false)
	WorldLandmarks.horizonOverride = -1
	DirHorde.setLensLast(S, [])
	var cs3: Array = _t31spot(S, A, float(tc.minDeg), float(tc.windowDeg))
	if not cs3.is_empty():
		A.x = float(cs3[0])
	A.y = SimFighter.floorFor(S, A, A.x, A.z) + 200.0
	var marked: Array = []
	for L in DirSwing.reach(S, DirSwing._frame(S, float(A.x)), A.y):
		if (String(L.kind) == "city" or String(L.kind) == "town") and not DirHorde.shown(S, int(L.id)):
			DirHorde.setShown(S, int(L.id))
			marked.append(int(L.id))
	var rn: Dictionary = _t31tip(S, A, {}, 1000)
	var fb1: String = String(tc.fallback)
	tc["fallback"] = "direction"
	var rd: Dictionary = _t31tip(S, A, {}, 1000)
	tc["fallback"] = fb1
	ok(fb1 == "none" and not cs3.is_empty() and not marked.is_empty() and rn.cues.is_empty() and not bool(rn.asked) and (rd.cues.is_empty() or String(rd.cues[0][0]) == "direction"),
		"T31 (section 7.1): %sthe unshown towns and cities in reach marked shown (%s), no building send: the data's fallback %s, no tip (%s); with fallback direction, the direction score's best or nothing (%s)" % ["" if not cs3.is_empty() and not marked.is_empty() else "saw nothing: ", str(marked), fb1, str(rn.cues), str(rd.cues)])
	SimCore.dispose(S)
	# two players: a standing partner past the sweep limit refuses it
	var S2: SimState = _horde(7, true, {"planetSize": "small", "aiLevel": "medium"})
	var A2 = S2.fighters[0]
	var B2 = S2.fighters[1]
	_t31live(S2, 400)
	if not _t31spot(S2, A2, 10.0, 60.0).is_empty():
		B2.x = SimWrap.wrap(A2.x + 2000.0)
		B2.y = SimFighter.floorFor(S2, B2, B2.x, B2.z)
		B2.state = "free"
		var rp: Dictionary = _t31tip(S2, A2, {}, 1000)
		B2.y = B2.y + 800.0
		var ra: Dictionary = _t31tip(S2, A2, {}, 1000)
		ok(not bool(rp.asked) and bool(ra.asked), "T31 two players: the partner standing 2000 units off, refused (%s); in the air, taken (%s)" % [str(rp.cues), str(ra.cues)])
	SimCore.dispose(S2)
	# a duel: nothing moves
	var h: Array = []
	for on in [0, 1]:
		DirSwing.setTipForce(on)
		DirSwing.setLensForce(on)
		var D := SimCore.createSim()
		SimCore.newMatch(D, 7, {"p1": true, "p2": true}, {"horde": false, "intro": false, "planet": 7, "touch": 2, "planetGen": 3})
		for t in range(600):
			SimCore.step(D, [null, null])
		h.append(SimHash.stateHash(D).gameplay)
		SimCore.dispose(D)
	ok(h[0] == h[1], "T31: a duel with the tips and the lens on is the duel with them off, tick for tick (%s)" % str(h))
	DirSwing.setTipForce(-1)
	DirSwing.setLensForce(-1)


## T32 (rulings-2026-12-15.md section 4.1): the rest swing aims at the lens (rest.swing.lens, off on main). At a rest, among its sizes it picks the
## one that ends with the best landmark in view behind the fight, near the middle; one not yet shown beats one shown; with none in reach, today's score.
func _t32() -> void:
	print("-- T32: the rest swing aims at the lens (rest.swing.lens)")
	var rc: Dictionary = SimHorde.data().rest.swing
	var half: float = float(DirSwing.cfg().landmark.viewHalfDeg)
	var S: SimState = _horde(7, false, {"planetSize": "small", "aiLevel": "medium"})
	var A = S.fighters[0]
	_t31live(S, 400)
	DirSwing.setRestForce(1)
	var pickAt: float = NAN
	var picks: Array = []
	for k in range(int(SimConst.W / DirBands.BH)):
		A.x = SimWrap.wrap(float(k) * DirBands.BH)
		A.y = SimFighter.floorFor(S, A, A.x, A.z) + 200.0
		picks = DirSwing._lensPicks(S, A, float(A.x), float(rc.minDeg), float(rc.maxDeg)).filter(func(e): return not DirHorde.shown(S, int(e.id)))
		if not picks.is_empty():
			pickAt = A.x
			break
	ok(not picks.is_empty(), "T32: a spot where a rest swing size can end with an unshown landmark in the lens (%s)" % str(picks.slice(0, 2)))
	if picks.is_empty():
		SimCore.dispose(S)
		return
	var on: Dictionary = _t32rest(S, A, 1)
	var best: Dictionary = picks[0]
	for e in picks:
		if float(e.s) > float(best.s):
			best = e
	var fr: Dictionary = DirSwing._frame(S, float(A.x))
	var lm = null
	for L in WorldLandmarks.inView(S, fr.M, maxf(0.0, float(A.y))):
		if int(L.id) == int(best.id):
			lm = L
	var endOff: float = absf(DirSwing._wrap180(DirSwing._phi(lm.q, fr) - float(best.turn) + 90.0)) if lm != null else 999.0
	ok(bool(on.asked) and absf(float(on.deg) - float(best.turn)) < 0.01 and endOff <= half and absf(float(on.deg)) >= float(rc.minDeg) and absf(float(on.deg)) <= float(rc.maxDeg),
		"T32: the rest swing turns %.1f deg, ending with the %s %d %.1f deg off straight behind (the lens %.1f; picks %s)" % [float(on.deg), String(best.kind), int(best.id), endOff, half, str(picks.slice(0, 3))])
	var un: float = float(best.s)
	DirHorde.setShown(S, int(best.id))
	var again: Array = DirSwing._lensPicks(S, A, float(A.x), float(rc.minDeg), float(rc.maxDeg))
	var sh: float = NAN
	for e in again:
		if int(e.id) == int(best.id):
			sh = float(e.s)
	ok(absf(un - sh - float(rc.lens.unshown)) < 0.01, "T32: the same %s once shown scores %.2f less (%.2f, then %.2f)" % [String(best.kind), float(rc.lens.unshown), un, sh])
	var off: Dictionary = _t32rest(S, A, 0)
	ok(bool(off.asked), "T32: with the lens off the rest swing still turns by today's score (%.1f deg)" % float(off.deg))
	_t32kept()
	DirSwing.lensBlindForTests = true   # (on the small planet every spot has some landmark a size could show: nothing in reach is staged)
	var a1: Dictionary = _t32rest(S, A, 1)
	var a0: Dictionary = _t32rest(S, A, 0)
	DirSwing.lensBlindForTests = false
	ok(bool(a1.asked) and absf(float(a1.deg) - float(a0.deg)) < 0.01, "T32: where no size shows a landmark, the lens on turns as today's score does (%.1f, off %.1f)" % [float(a1.deg), float(a0.deg)])
	DirSwing.setRestForce(-1)
	DirSwing.setLensForce(-1)
	SimCore.dispose(S)
	_t32planet()


## Game Design, rulings-2026-12-18.md section 9: the lens is shelved on the small planet. With the lens on in the data (no tool's force) it acts on a
## planet of at least lens.minPlanet's size: not on the small planet, on medium and big. With minPlanet "" it acts on any; with a size
## sizes.json doesn't name, on none. Each is a match of that size: the planet is the setup's choice (SimConst.NC).
func _t32planet() -> void:
	var lc: Dictionary = SimHorde.data().rest.swing.lens
	var keep: Dictionary = lc.duplicate(true)
	DirSwing.setLensForce(-1)
	lc["enabled"] = true
	var got: Dictionary = {}
	for size in ["small", "medium", "big"]:
		var S: SimState = _horde(7, false, {"planetSize": size, "aiLevel": "medium"})
		got[size] = DirSwing.lensOn()
		if size == "small":
			lc["minPlanet"] = ""
			got["small, minPlanet none"] = DirSwing.lensOn()
			lc["minPlanet"] = "nowhere"
			got["small, minPlanet unknown"] = DirSwing.lensOn()
			lc["minPlanet"] = keep.get("minPlanet", "")
		SimCore.dispose(S)
	for k in keep:
		lc[k] = keep[k]
	ok(String(keep.get("minPlanet", "")) == "medium" and not bool(got.small) and bool(got.medium) and bool(got.big) and bool(got["small, minPlanet none"]) and not bool(got["small, minPlanet unknown"]),
		"T32 (12-18 section 9): with the lens on in the data, lens.minPlanet %s: it acts by planet %s" % [str(keep.get("minPlanet", "")), str(got)])


## Section 8.2's row: a city already shown sits where a 45-degree turn keeps it in the lens, every other landmark in reach is shown, and the
## last rest turned 45 degrees that way. The rest's size is today's score's, variety's costs and all: the same as with no landmark in reach
## (lensBlindForTests). The staging: with the city unshown, the rest takes its 45. Staged with the sight cap off (tip.sightD 0), as T31 is,
## on T33's planets in turn (medium first) until one has such a city: seed 7's small planet has none.
func _t32kept() -> void:
	var tc: Dictionary = SimHorde.data().tip
	var cap = tc.get("sightD", 0.0)
	tc["sightD"] = 0.0
	DirSwing.setLensForce(1)   # (the shown list is kept, its slots sized, while the lens is on)
	var rc: Dictionary = SimHorde.data().rest.swing
	var lo: float = float(rc.minDeg)
	var got: Array = []
	for st in T33_STAGES:
		var S: SimState = _horde(7, false, {"planetSize": String(st[0]), "planet": int(st[1]), "aiLevel": "medium"})
		var A = S.fighters[0]
		_t31live(S, 400)
		var city = _t32city(S, A, lo, float(rc.maxDeg))
		if city != null:
			got = [S, A, city, "%s planet %d" % [String(st[0]), int(st[1])]]
			break
		SimCore.dispose(S)
	ok(not got.is_empty(), "T32 (section 8.2): a spot where a %.0f-degree turn keeps a city in the lens (%s)" % [lo, str(got.slice(2))])
	if not got.is_empty():
		_t32keptStaged(got[0], got[1], got[2], lo)
		SimCore.dispose(got[0])
	tc["sightD"] = cap


## The first spot on the ring, in 1 bh steps, where a lo-degree turn keeps a city in the lens: its pick, the seat left there; null for none.
func _t32city(S: SimState, A, lo: float, hi: float):
	for k in range(int(SimConst.W / DirBands.BH)):
		A.x = SimWrap.wrap(float(k) * DirBands.BH)
		A.y = SimFighter.floorFor(S, A, A.x, A.z) + 200.0
		for e in DirSwing._lensPicks(S, A, float(A.x), lo, hi):
			if String(e.kind) == "city" and absf(absf(float(e.turn)) - lo) < 0.01:
				return e
	return null


func _t32keptStaged(S: SimState, A, city: Dictionary, lo: float) -> void:
	for L in DirSwing.reach(S, DirSwing._frame(S, float(A.x)), maxf(0.0, float(A.y))):
		DirHorde.setShown(S, int(L.id))
	var side: int = 1 if float(city.turn) > 0.0 else -1
	DirSwing.setLandForce(0)   # (the lens rule alone; with rest_land on, open land comes first: _t32open)
	var kept: Dictionary = _t32after(S, A, lo, side)
	DirSwing.lensBlindForTests = true
	var score: Dictionary = _t32after(S, A, lo, side)
	DirSwing.lensBlindForTests = false
	DirHorde._setBit(S, DirHorde.T_SHOWN, int(city.id), false)
	var fresh: Dictionary = _t32after(S, A, lo, side)
	DirHorde.setShown(S, int(city.id))
	ok(bool(kept.asked) and absf(float(kept.deg) - float(score.deg)) < 0.01 and absf(float(fresh.deg) - float(city.turn)) < 0.01,
		"T32 (section 8.2): the city %d already shown, a %.0f-degree turn would keep it in the lens, the last rest %.0f that way: this rest turns %.1f, today's score's %.1f; unshown, it takes the city's %.1f (%.1f)" % [int(city.id), lo, lo * side, float(kept.deg), float(score.deg), float(city.turn), float(fresh.deg)])
	_t32open(S, A, city, lo, side)
	DirSwing.setLandForce(-1)


## A rest swing asked as _t32rest does (the lens on), after a last rest of `size` degrees to `side`, long since run.
## With rest_land on (EP, 2026-12-31): open land comes first, a city second. The same unshown city, with staged land (DirSwing.landForTests): it's taken over flat land, and not from behind a hill.
func _t32open(S: SimState, A, city: Dictionary, lo: float, side: int) -> void:
	DirHorde._setBit(S, DirHorde.T_SHOWN, int(city.id), false)
	var fr: Dictionary = DirSwing._frame(S, float(A.x))
	var to: float = float(city.turn)
	DirSwing.landForTests = func(_q): return 0.0
	DirSwing.setLandForce(1)
	var open: Dictionary = _t32after(S, A, lo, side)
	var hill: Callable = func(q):
		var M: Array = fr.M
		var d: float = acos(clampf(float(q[0]) * M[0] + float(q[1]) * M[1] + float(q[2]) * M[2], -1.0, 1.0)) * SimField.R / DirBands.BH
		return 12.0 * DirBands.BH if d > 3.0 and d < 10.0 and absf(DirSwing._wrap180(DirSwing._phi(q, fr) - to - 90.0)) < 30.0 else 0.0
	DirSwing.landForTests = hill
	DirSwing.setLandForce(1)   # (it also forgets the flat land)
	var over: float = DirSwing.landOver(S, float(A.x), to)
	var behind: Dictionary = _t32after(S, A, lo, side)
	DirSwing.setLandForce(0)
	var off: Dictionary = _t32after(S, A, lo, side)
	DirSwing.landForTests = Callable()
	DirHorde.setShown(S, int(city.id))
	ok(bool(open.asked) and absf(float(open.deg) - to) < 0.01, "T32 (section 8.2), rest_land on, open land: the unshown city %d is taken (%.1f, its turn %.1f)" % [int(city.id), float(open.deg), to])
	ok(over > 1.0 and bool(behind.asked) and absf(float(behind.deg) - to) > 1.0 and absf(float(off.deg) - to) < 0.01,
		"T32 (section 8.2), rest_land on, a hill %.1f body heights over the line there: the city isn't taken (%.1f; control, rest_land off, %.1f)" % [over, float(behind.deg), float(off.deg)])


func _t32after(S: SimState, A, size: float, side: int) -> Dictionary:
	DirSwing.setLensForce(1)
	S.swing.active = false
	DirSwing._s(S, DirSwing.W_LAST, 1)
	DirSwing._s(S, DirSwing.W_SIZE, int(round(size)))
	DirSwing._s(S, DirSwing.W_SIDE, side)
	S.out.fx.clear()
	DirSwing.atRest(S, 600, 600)
	var deg: float = NAN
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "swing_place" and String(e.source) == "rest":
			deg = float(e.amount)
	var asked: bool = S.swing.active
	S.out.fx.clear()
	S.swing.active = false
	return {"asked": asked, "deg": deg}


## T33 (Game Design, rulings-2026-12-15.md section 6.1): until World's sight matches the picture, every reader of the shown list counts the
## landmarks within tip.sightD of the player only. An unshown city in sight about 8,000 units out isn't marked shown from the lens, isn't
## named by the view read, gets no tip toward it and no rest swing to it. Each part is staged where, with the cap off (sightD 0), the same
## city is marked, named, aimed at and swung to, so the staging is proved.
func _t33() -> void:
	print("-- T33: the sight cap (horde.json tip.sightD)")
	var tc: Dictionary = SimHorde.data().tip
	var rc: Dictionary = SimHorde.data().rest.swing
	var keep: float = float(tc.get("sightD", 0.0))
	# Since World's sight fix (58584b237) the data's cap is 0, none (section 6.1: the cap comes off). The cap stays in the code, so it's tested
	# here alone at the ruling's 6,000, with every landmark in reach showing (DirSwing.sightAllForTests): the picture's test is T34's.
	var cap: float = 6000.0
	tc["sightD"] = cap
	DirSwing.sightAllForTests = true
	var half: float = float(DirSwing.cfg().landmark.viewHalfDeg)
	var S: SimState = null
	var A = null
	DirSwing.setTipForce(1)
	DirSwing.setLensForce(1)
	DirSwing.setRestForce(1)
	print("T33: the cap %.0f units (the data's %.0f)" % [cap, keep])
	# the shown list and the view read: a city in the lens
	var inLens := func(S_: SimState, A_) -> Array:
		var fr: Dictionary = DirSwing._frame(S_, float(A_.x))
		var ids: Array = []
		for L in WorldLandmarks.inView(S_, fr.M, A_.y):
			if String(L.kind) == "city" and absf(DirSwing._wrap180(DirSwing._phi(L.q, fr) + 90.0)) <= half - 1.0 and DirSwing._phi(L.q, fr) < 0.0:
				ids.append(int(L.id))
		return ids
	var g1: Array = _t33stage(inLens)
	var s1: Array = [] if g1.is_empty() else g1[2]
	ok(not s1.is_empty(), "T33: a spot with a city in the lens 7,000 to 9,500 units out (%s)" % str(g1.slice(2)))
	if not s1.is_empty():
		S = g1[0]
		A = g1[1]
		var id1: int = int(s1[1])
		var got: Array = []
		for sd in [cap, 0.0]:
			tc["sightD"] = sd
			DirHorde._setBit(S, DirHorde.T_SHOWN, id1, false)
			DirHorde.setLensLast(S, [])
			DirSwing._showSample(S)
			DirSwing._showSample(S)
			got.append([DirHorde.shown(S, id1), _viewKeys(S).has("L%d" % id1)])
		tc["sightD"] = cap
		DirHorde._setBit(S, DirHorde.T_SHOWN, id1, false)
		DirHorde.setLensLast(S, [])
		ok(not bool(got[0][0]) and not bool(got[0][1]) and bool(got[1][0]) and bool(got[1][1]),
			"T33: an unshown city in the lens %.0f units out isn't marked shown in two samples (%s) or named by the view read (%s); with the cap off it is (%s, %s)" % [float(s1[2]), str(got[0][0]), str(got[0][1]), str(got[1][0]), str(got[1][1])])
		SimCore.dispose(S)
	# the tips: a city the tip would aim at
	var tipsAt := func(S_: SimState, A_) -> Array:
		var aim: Dictionary = DirSwing._tipAim(S_, A_, float(A_.x))
		return [int(aim.id)] if String(aim.get("kind", "")) == "city" else []
	var g2: Array = _t33stage(tipsAt)
	var s2: Array = [] if g2.is_empty() else g2[2]
	ok(not s2.is_empty(), "T33: a spot where, uncapped, the tip aims at a city 7,000 to 9,500 units out (%s)" % str(g2.slice(2)))
	if not s2.is_empty():
		S = g2[0]
		A = g2[1]
		var id2: int = int(s2[1])
		var on2: Dictionary = _t31tip(S, A, {}, 1000)
		tc["sightD"] = 0.0
		var off2: Dictionary = _t31tip(S, A, {}, 1000)
		tc["sightD"] = cap
		ok(String(on2.aimId) != str(id2) and String(off2.aimId) == str(id2),
			"T33: an unshown city %.0f units out gets no tip toward it (aimed at %s: %s); with the cap off the tip goes its way (%s)" % [float(s2[2]), String(on2.aimId), str(on2.cues), str(off2.cues)])
		SimCore.dispose(S)
	# the rest swing: a city its lens would pick
	var swingsTo := func(S_: SimState, A_) -> Array:
		var bp = null
		for pk in DirSwing._lensPicks(S_, A_, float(A_.x), float(rc.minDeg), float(rc.maxDeg)):
			if bp == null or float(pk.s) > float(bp.s):
				bp = pk
		return [int(bp.id)] if bp != null and String(bp.kind) == "city" else []
	var g3: Array = _t33stage(swingsTo)
	var s3: Array = [] if g3.is_empty() else g3[2]
	ok(not s3.is_empty(), "T33: a spot where, uncapped, the rest swing's lens picks a city 7,000 to 9,500 units out (%s)" % str(g3.slice(2)))
	if not s3.is_empty():
		S = g3[0]
		A = g3[1]
		var id3: int = int(s3[1])
		var picks: Array = DirSwing._lensPicks(S, A, float(A.x), float(rc.minDeg), float(rc.maxDeg))
		DirSwing.landForTests = func(_q): return 0.0   # (open land all round: with rest_land on, a hill before the city would turn the swing elsewhere, cap or no cap)
		DirSwing.setLandForce(-1)   # (forgets the land read so far)
		var on3: Dictionary = _t32rest(S, A, 1)
		tc["sightD"] = 0.0
		var turn: float = NAN
		for pk in DirSwing._lensPicks(S, A, float(A.x), float(rc.minDeg), float(rc.maxDeg)):
			if int(pk.id) == id3:
				turn = float(pk.turn)
		var off3: Dictionary = _t32rest(S, A, 1)
		DirSwing.landForTests = Callable()
		DirSwing.setLandForce(-1)
		tc["sightD"] = cap
		ok(not picks.any(func(pk): return int(pk.id) == id3) and absf(float(off3.deg) - turn) < 0.01 and absf(float(on3.deg) - turn) >= 0.01,
			"T33: an unshown city %.0f units out isn't among the rest swing's picks (%s) and the swing turns %.1f deg; with the cap off it turns %.1f to it (its turn %.1f)" % [float(s3[2]), str(picks.map(func(pk): return [int(pk.id), String(pk.kind)])), float(on3.deg), float(off3.deg), turn])
		SimCore.dispose(S)
	DirSwing.setTipForce(-1)
	DirSwing.setLensForce(-1)
	DirSwing.setRestForce(-1)
	DirSwing.sightAllForTests = false
	tc["sightD"] = keep


## T35 (Game Design, rulings-2026-12-18.md section 8): how close a Pile-On seat is to going down.
## - 8.1: the body's stages read horde.json worn.half and worn.quarter (0.5 and 0.25, as the code had them); DirHorde.stage, UI's plate read,
##   writes and sizes nothing.
## - 8.2: with the grace on (down.lastGrace; down.lastGraceTicks 120), two seats standing in the pack's reach, each put on its last legs a second
##   apart: neither goes down until its own grace is spent, and a blow inside it lands as an ordinary hit. With it off, the first unguarded blow
##   on the last legs puts a seat down, as before.
func _t35() -> void:
	print("-- T35: the down warning (horde.json worn, down.lastGrace)")
	var w: Dictionary = SimHorde.data().worn
	var S: SimState = _horde(5, true, {"aiLevel": "medium"})
	var P = S.fighters[0]
	var n0: int = P.act.dirI.size()
	var q: float = float(w.quarter)
	P.hp = 0.28 * P.maxhp
	var s28: int = DirHorde.stage(P)
	w["quarter"] = 0.3
	var s28b: int = DirHorde.stage(P)
	w["quarter"] = q
	P.hp = 0.5 * P.maxhp
	var sHalf: int = DirHorde.stage(P)
	P.hp = 0.0
	var sLast: int = DirHorde.stage(P)
	var left: int = DirHorde.graceLeft(S, P)
	ok(float(w.half) == 0.5 and q == 0.25 and s28 == 1 and s28b == 2 and sHalf == 1 and sLast == 3 and P.act.dirI.size() == n0 and left == 0,
		"T35 (8.1): the stages read horde.json worn (half %.2f, quarter %.2f): 28%% of the body is stage %d, %d with the quarter at 0.3; half %d; spent %d; the reads sized nothing (%d slots, %d)" % [float(w.half), q, s28, s28b, sHalf, sLast, n0, P.act.dirI.size()])
	SimCore.dispose(S)
	var got: Array = []
	for g in [0, 1]:
		DirHorde.setGraceForce(g)
		got.append(_t35grace())
	DirHorde.setGraceForce(-1)
	var off: Dictionary = got[0]
	var on: Dictionary = got[1]
	var gt: int = DirHorde.graceTicks()
	ok(int(off.down[0]) > 0 and int(off.absorbed[0]) == 0 and int(off.down[1]) > 0 and int(off.absorbed[1]) == 0,
		"T35 (8.2) the grace off: each seat down at its first unguarded blow on its last legs (seat 0 %d ticks after, seat 1 %d; blows before it %s)" % [int(off.down[0]) - int(off.start[0]), int(off.down[1]) - int(off.start[1]), str(off.absorbed)])
	var each: bool = int(on.down[0]) > 0 and int(on.down[1]) > 0 and int(on.down[0]) - int(on.start[0]) >= gt and int(on.down[1]) - int(on.start[1]) >= gt
	ok(each and int(on.absorbed[0]) + int(on.absorbed[1]) > 0,
		"T35 (8.2) the grace on, %d ticks: each seat down only once its own grace is spent (seat 0 %d ticks after its last legs, seat 1 %d, a second later), and %s blows inside a grace landed as ordinary hits" % [gt, int(on.down[0]) - int(on.start[0]), int(on.down[1]) - int(on.start[1]), str(on.absorbed)])


## Two seats, both players standing still in the pack's reach, full bodies until each is put on its last legs (seat 1 a second after seat 0);
## until both are down: each one's tick on its last legs, its down, and the unguarded blows it took between them that didn't put it down.
func _t35grace() -> Dictionary:
	var S: SimState = _horde(5, true, {"aiLevel": "medium"})
	var r := {"start": [-1, -1], "down": [-1, -1], "absorbed": [0, 0]}
	var tk: Array = [0, 0]
	for t in range(4000):
		for k in range(2):
			var P = S.fighters[k]
			if int(r.start[k]) < 0:
				if t == 400 + 60 * k:
					P.hp = 0.0
					r.start[k] = S.tick
					tk[k] = int(P.hd.taken)
				else:
					P.hp = P.maxhp
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		for k in range(2):
			var P = S.fighters[k]
			if int(r.start[k]) >= 0 and int(r.down[k]) < 0 and P.hd.phase == 7:
				r.down[k] = S.tick
				r.absorbed[k] = int(P.hd.taken) - int(tk[k]) - 1   # (the blow that put it down counts in taken)
		if int(r.down[0]) >= 0 and int(r.down[1]) >= 0:
			break
	SimCore.dispose(S)
	return r


## Game Design, rulings-2026-12-18.md section 8.3's line (horde_check --trial --downline=<seeds> [--levels=medium,hard]): Encounter's fighting
## pad (_hunter, a press every 15 ticks, never a guard; --pad=slow presses a quarter as often, so the body wears down) on seat 0, each seed at
## each level, the grace off and on. The plate is read each tick as UI's is
## (DirHorde.stage). Judged: with the grace on, every down at least 2 s after its seat's NEARLY BEATEN first showed; both ways, every seat whose
## body passed a quarter showed WEARING DOWN before NEARLY BEATEN. Reported: downs a run with the grace and without, the time on the last legs.
func _downLine(seeds: Array) -> void:
	var levels: Array = ["medium", "hard"]
	var pad: String = "hunter"
	for b in OS.get_cmdline_user_args():
		if b.begins_with("--levels="):
			levels = Array(b.get_slice("=", 1).split(","))
		if b.begins_with("--pad="):
			pad = b.get_slice("=", 1)
	var t0: int = Time.get_ticks_msec()
	var two: int = int(2 * DirData.TICKS_PER_SEC)
	for lv in levels:
		for g in [0, 1]:
			DirHorde.setGraceForce(g)
			var c := {"runs": 0, "downs": 0, "early": 0, "skipped": 0, "lastT": 0, "passed": 0, "minGap": -1}
			for sd in seeds:
				var r: Dictionary = _downRun(int(sd), String(lv), two, pad)
				for k in ["runs", "downs", "early", "skipped", "lastT", "passed"]:
					c[k] = int(c[k]) + int(r[k])
				if int(r.minGap) >= 0:
					c["minGap"] = int(r.minGap) if int(c.minGap) < 0 else mini(int(c.minGap), int(r.minGap))
			var runs: int = maxi(1, int(c.runs))
			print("DOWNLINE %s pad, %s, grace %s: %d runs, %d downs (%.2f a run); %d under 2 s after NEARLY BEATEN (the closest %d ticks); %d of %d seats past a quarter skipped WEARING DOWN; %.1f s a run on the last legs" % [pad, lv, "on" if g == 1 else "off", int(c.runs), int(c.downs), float(c.downs) / runs, int(c.early), int(c.minGap), int(c.skipped), int(c.passed), float(c.lastT) / DirData.TICKS_PER_SEC / runs])
			if g == 1:
				ok(int(c.early) == 0, "8.3 %s pad, %s: every down at least 2 s after its seat's NEARLY BEATEN first showed (%d downs, the closest %d ticks)" % [pad, lv, int(c.downs), int(c.minGap)])
			ok(int(c.skipped) == 0, "8.3 %s pad, %s, grace %s: every seat past a quarter showed WEARING DOWN before NEARLY BEATEN (%d of %d skipped it)" % [pad, lv, "on" if g == 1 else "off", int(c.skipped), int(c.passed)])
	DirHorde.setGraceForce(-1)
	print("DOWNLINE took %d s" % ((Time.get_ticks_msec() - t0) / 1000))


## One run of the line: seat 0's pad until the run is over (or 40,000 ticks). A descent is the body from over a quarter to the last legs; WEARING DOWN
## showed in it if any tick read stage 2 before the first that read 3.
func _downRun(seed: int, level: String, two: int, pad: String = "hunter") -> Dictionary:
	var S: SimState = _horde(seed, false, {"aiLevel": level})
	var P = S.fighters[0]
	var r := {"runs": 1, "downs": 0, "early": 0, "skipped": 0, "lastT": 0, "passed": 0, "minGap": -1}
	var prev: int = DirHorde.stage(P)
	var wear: bool = prev == 2
	var lastAt: int = -1
	var was: bool = false
	var passed: bool = false
	for t in range(40000):
		if S.horde.over != 0:
			break
		var i: SimIntent = _hunter(S, 0, t, "xyb")
		if pad == "slow" and (t / 15) % 4 != 0:
			i.light = false   # (the slow pad: one press in four)
			i.heavy = false
			i.sig = false
		SimCore.step(S, [i, null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		var down: bool = P.hd.phase == 7
		if down and not was:
			r["downs"] = int(r.downs) + 1
			var gap: int = S.tick - lastAt if lastAt >= 0 else -1
			if gap < two:
				r["early"] = int(r.early) + 1
			r["minGap"] = gap if int(r.minGap) < 0 else mini(int(r.minGap), gap)
		was = down
		if down:
			continue
		var st: int = DirHorde.stage(P)
		if st == 3:
			r["lastT"] = int(r.lastT) + 1
		if st >= 2 and not passed:
			passed = true
			r["passed"] = 1
		if st == 2:
			wear = true
		if st == 3 and prev != 3:
			lastAt = S.tick
			if not wear:
				r["skipped"] = int(r.skipped) + 1
		if st < 2:
			wear = false
		prev = st
	SimCore.dispose(S)
	return r


## T34 (World's sight fix, 58584b237; Game Design, rulings-2026-12-15.md section 4.3: World's sight is brought to the picture): every reader of
## the shown list asks the picture. A landmark in inView's lens the picture doesn't show (the curve, the ground between, the frame's bottom edge)
## isn't marked shown and isn't named by the view read; one the rest swing could turn into the lens, or the tips could bring straight behind, but
## the picture wouldn't show there, isn't picked or aimed at. Each is staged where, with every landmark showing (DirSwing.sightAllForTests), the
## same landmark is marked, named, picked and aimed at, so the staging is proved.
func _t34() -> void:
	print("-- T34: the readers ask the picture (WorldLandmarks.sees)")
	var rc: Dictionary = SimHorde.data().rest.swing
	var half: float = float(DirSwing.cfg().landmark.viewHalfDeg)
	var close: float = float(DirSwing.cfg().nudge.closeD)
	var S: SimState = _horde(7, false, {"planetSize": "small", "aiLevel": "medium"})
	var A = S.fighters[0]
	_t31live(S, 400)
	DirSwing.setTipForce(1)
	DirSwing.setLensForce(1)
	DirSwing.setRestForce(1)
	# the shown list and the view read: one in the lens now
	var inLens := func(S_: SimState, A_) -> Array:
		var fr: Dictionary = DirSwing._frame(S_, float(A_.x))
		var out: Array = []
		for L in WorldLandmarks.inView(S_, fr.M, A_.y):
			var ph: float = DirSwing._phi(L.q, fr)
			if ph < 0.0 and absf(ph + 90.0) <= half - 1.0:
				out.append([int(L.id), 0.0])
		return out
	var s1: Array = _t34spot(S, A, inLens)
	ok(not s1.is_empty(), "T34: a spot with a landmark in the lens, %.0f units out or more, the picture doesn't show (%s)" % [close + 500.0, str(s1)])
	if not s1.is_empty():
		var id1: int = int(s1[1])
		var got: Array = []
		for all in [false, true]:
			DirSwing.sightAllForTests = all
			DirHorde._setBit(S, DirHorde.T_SHOWN, id1, false)
			DirHorde.setLensLast(S, [])
			DirSwing._showSample(S)
			DirSwing._showSample(S)
			got.append([DirHorde.shown(S, id1), _viewKeys(S).has("L%d" % id1)])
		DirSwing.sightAllForTests = false
		DirHorde._setBit(S, DirHorde.T_SHOWN, id1, false)
		DirHorde.setLensLast(S, [])
		ok(not bool(got[0][0]) and not bool(got[0][1]) and bool(got[1][0]) and bool(got[1][1]),
			"T34: a %s in the lens %.0f units out that the picture hides (%s) isn't marked shown in two samples (%s) or named by the view read (%s); shown, it is (%s, %s)" % [String(s1[2]), float(s1[3]), String(s1[4]), str(got[0][0]), str(got[0][1]), str(got[1][0]), str(got[1][1])])
	# the rest swing: one a size could end with in the lens
	var swingsTo := func(S_: SimState, A_) -> Array:
		var out: Array = []
		for pk in DirSwing._lensPicks(S_, A_, float(A_.x), float(rc.minDeg), float(rc.maxDeg)):
			out.append([int(pk.id), float(pk.turn)])
		return out
	var s2: Array = _t34spot(S, A, swingsTo)
	ok(not s2.is_empty(), "T34: a spot where a rest swing size would end with a landmark in the lens the picture wouldn't show there (%s)" % str(s2))
	if not s2.is_empty():
		var id2: int = int(s2[1])
		var real: Array = DirSwing._lensPicks(S, A, float(A.x), float(rc.minDeg), float(rc.maxDeg))
		DirSwing.sightAllForTests = true
		var all2: Array = DirSwing._lensPicks(S, A, float(A.x), float(rc.minDeg), float(rc.maxDeg))
		DirSwing.sightAllForTests = false
		ok(not real.any(func(pk): return int(pk.id) == id2) and all2.any(func(pk): return int(pk.id) == id2),
			"T34: a %s a %.1f deg rest swing would bring into the lens, hidden there (%s), isn't among its picks (%s); shown, it is" % [String(s2[2]), float(s2[5]), String(s2[4]), str(real.map(func(pk): return [int(pk.id), String(pk.kind)]))])
	# the tips: a town or city they'd bring straight behind
	var tipsAt := func(S_: SimState, A_) -> Array:
		var aim: Dictionary = DirSwing._tipAim(S_, A_, float(A_.x))
		return [[int(aim.id), float(aim.turn)]] if (String(aim.get("kind", "")) == "city" or String(aim.get("kind", "")) == "town") else []
	var s3: Array = _t34spot(S, A, tipsAt)
	ok(not s3.is_empty(), "T34: a spot where the tips would aim at a town or city the picture wouldn't show straight behind (%s)" % str(s3))
	if not s3.is_empty():
		var id3: int = int(s3[1])
		var on3: Dictionary = _t31tip(S, A, {}, 1000)
		DirSwing.sightAllForTests = true
		var all3: Dictionary = _t31tip(S, A, {}, 1000)
		DirSwing.sightAllForTests = false
		ok(String(on3.aimId) != str(id3) and String(all3.aimId) == str(id3),
			"T34: a %s the picture wouldn't show straight behind (%s) gets no tip toward it (aimed at %s: %s); shown, the tip goes its way (%s)" % [String(s3[2]), String(s3[4]), String(on3.aimId), str(on3.cues), str(all3.cues)])
	DirSwing.setTipForce(-1)
	DirSwing.setLensForce(-1)
	DirSwing.setRestForce(-1)
	SimCore.dispose(S)


## A spot for the seat where want(S, A), every landmark showing, names a landmark (with the turn it would take, [id, turn]) that is more than
## nudge.closeD + 500 out, unshown, and that the picture wouldn't show after that turn: the first on the ring, searched in 1 bh steps.
## [x, id, kind, its distance, why (World's), turn], [] for none; the seat is left there.
func _t34spot(S: SimState, A, want: Callable) -> Array:
	var close: float = float(DirSwing.cfg().nudge.closeD)
	for k in range(int(SimConst.W / DirBands.BH)):
		A.x = SimWrap.wrap(float(k) * DirBands.BH)
		A.y = SimFighter.floorFor(S, A, A.x, A.z) + 200.0
		DirSwing.sightAllForTests = true
		var pairs: Array = want.call(S, A)
		DirSwing.sightAllForTests = false
		if pairs.is_empty():
			continue
		var fr: Dictionary = DirSwing._frame(S, float(A.x))
		var M: Array = fr.M
		for L in WorldLandmarks.inView(S, M, A.y):
			for pr in pairs:
				if int(pr[0]) != int(L.id) or DirHorde.shown(S, int(L.id)):
					continue
				var q: Array = L.q
				var d: float = WorldPlanet.acosf(clampf(float(q[0]) * M[0] + float(q[1]) * M[1] + float(q[2]) * M[2], -1.0, 1.0)) * SimField.R
				var r: Dictionary = DirSwing.seesAfter(S, fr, A.y, L, float(pr[1]))
				if d > close + 500.0 and not bool(r.shows):
					return [A.x, int(L.id), String(L.kind), d, String(r.why), float(pr[1])]
	return []


## The planets T33 stages on, in turn, until one has a spot: [size, planet]. Medium first (what most matches play); on the small planet
## 8,000 units is most of the way round, so a city that far is seldom in the lens there.
const T33_STAGES: Array = [["medium", 7], ["medium", 3], ["medium", 11], ["big", 7], ["big", 3], ["small", 7]]


## A staged match (400 live ticks in) with a _t33spot for want: [S, A, the spot, "size planet"], [] for none on any of T33_STAGES. The
## match is the caller's to dispose; the others are disposed here.
func _t33stage(want: Callable) -> Array:
	for st in T33_STAGES:
		var S: SimState = _horde(7, false, {"planetSize": String(st[0]), "planet": int(st[1]), "aiLevel": "medium"})
		var A = S.fighters[0]
		_t31live(S, 400)
		var spot: Array = _t33spot(S, A, want)
		if not spot.is_empty():
			return [S, A, spot, "%s planet %d" % [String(st[0]), int(st[1])]]
		SimCore.dispose(S)
	return []


## A spot for the seat where want(S, A), with the cap off, names an unshown city in sight 7,000 to 9,500 units from the seat: the one nearest
## 8,000 on the ring, searched in 1 bh steps. [x, id, its distance], [] for none; the seat is left there (the cap as the data has it).
func _t33spot(S: SimState, A, want: Callable) -> Array:
	var tc: Dictionary = SimHorde.data().tip
	var cap: float = float(tc.get("sightD", 0.0))
	tc["sightD"] = 0.0
	var best: Array = []
	for k in range(int(SimConst.W / DirBands.BH)):
		A.x = SimWrap.wrap(float(k) * DirBands.BH)
		A.y = SimFighter.floorFor(S, A, A.x, A.z) + 200.0
		var ids: Array = want.call(S, A)
		if ids.is_empty():
			continue
		var M: Array = DirSwing._frame(S, float(A.x)).M
		for L in WorldLandmarks.inView(S, M, A.y):
			if not ids.has(int(L.id)) or String(L.kind) != "city" or DirHorde.shown(S, int(L.id)):
				continue
			var q: Array = L.q
			var d: float = WorldPlanet.acosf(clampf(float(q[0]) * M[0] + float(q[1]) * M[1] + float(q[2]) * M[2], -1.0, 1.0)) * SimField.R
			if d >= 7000.0 and d <= 9500.0 and (best.is_empty() or absf(d - 8000.0) < absf(float(best[2]) - 8000.0)):
				best = [A.x, int(L.id), d]
	tc["sightD"] = cap
	if not best.is_empty():
		A.x = float(best[0])
		A.y = SimFighter.floorFor(S, A, A.x, A.z) + 200.0
	return best


## Steps a staged match n live ticks with nobody pressing, the seat kept up (so the live clock is past the tips' gaps).
func _t31live(S: SimState, n: int) -> void:
	for t in range(n):
		S.fighters[0].hp = S.fighters[0].maxhp
		SimCore.step(S, [null, null, null, null, null])
	S.out.fx.clear()
	S.out.feed.clear()


## A spot for the seat where an unshown town or city in sight is lo to hi degrees off straight behind: [x, id, kind, off], [] for none. Not
## flown by: more than nudge.closeD and 50 units from its edge (section 7.2). In reach (DirSwing.reach: within tip.sightD, 0 for no cap),
## and the picture would show it straight behind, as the tips ask.
func _t31spot(S: SimState, A, lo: float, hi: float, notId: int = -1) -> Array:
	for k in range(int(SimConst.W / DirBands.BH)):
		A.x = SimWrap.wrap(float(k) * DirBands.BH)
		A.y = SimFighter.floorFor(S, A, A.x, A.z) + 200.0
		var fr: Dictionary = DirSwing._frame(S, float(A.x))
		var M: Array = fr.M
		for L in DirSwing.reach(S, fr, A.y):
			var o: float = absf(DirSwing._wrap180(DirSwing._phi(L.q, fr) + 90.0))
			if not DirSwing.showsAfter(S, fr, A.y, L, DirSwing._wrap180(DirSwing._phi(L.q, fr) + 90.0)):
				continue   # (the picture wouldn't show it straight behind: the tips don't aim at it)
			var far: bool = WorldPlanet.acosf(clampf(float(L.q[0]) * M[0] + float(L.q[1]) * M[1] + float(L.q[2]) * M[2], -1.0, 1.0)) * SimField.R - float(L.rad) > float(DirSwing.cfg().nudge.closeD) + 50.0
			if far and (String(L.kind) == "city" or String(L.kind) == "town") and int(L.id) != notId and not DirHorde.shown(S, int(L.id)) and o >= lo and o <= hi:
				return [A.x, int(L.id), String(L.kind), o]
	return []


## A spot on the ring inside a town's or city's edge, past nudge.closeD of its point and inside tip.sightD (the cap is to the point): the one
## nearest 500 units inside the edge. [x, id, kind, distance to the point, radius, how far inside the edge], [] for none.
func _t31stand(S: SimState, A) -> Array:
	var close: float = float(DirSwing.cfg().nudge.closeD)
	var cap: float = float(SimHorde.data().tip.get("sightD", 0.0))
	WorldLandmarks.horizonOverride = 0
	var all: Array = WorldLandmarks.inView(S, DirSwing._frame(S, float(A.x)).M, 0.0)
	WorldLandmarks.horizonOverride = -1
	var best: Array = []
	for k in range(int(SimConst.W / 50.0)):
		var x: float = SimWrap.wrap(float(k) * 50.0)
		var M: Array = DirSwing._frame(S, x).M
		for L in all:
			if String(L.kind) != "city" and String(L.kind) != "town":
				continue
			var d: float = WorldPlanet.acosf(clampf(float(L.q[0]) * M[0] + float(L.q[1]) * M[1] + float(L.q[2]) * M[2], -1.0, 1.0)) * SimField.R
			var inside: float = float(L.rad) - d
			if d <= close + 50.0 or inside < 0.0 or (cap > 0.0 and d > cap - 50.0):
				continue
			if best.is_empty() or absf(inside - 500.0) < absf(float(best[5]) - 500.0):
				best = [x, int(L.id), String(L.kind), d, float(L.rad), inside]
	return best


## How far landmark id is off straight behind the fight from the seat now, degrees.
func _t31off(S: SimState, A, id: int) -> float:
	var fr: Dictionary = DirSwing._frame(S, float(A.x))
	for L in WorldLandmarks.inView(S, fr.M, maxf(0.0, float(A.y))):
		if int(L.id) == id:
			return absf(DirSwing._wrap180(DirSwing._phi(L.q, fr) + 90.0))
	return 999.0


## A spot for the seat with a building off the ring near it (the ring searched in 1 bh steps): [index, its turn], [] for none.
func _t31building(S: SimState, A) -> Array:
	var side: int = 1 if float(A.face) >= 0.0 else -1
	for k in range(int(SimConst.W / DirBands.BH)):
		A.x = SimWrap.wrap(float(k) * DirBands.BH)
		var fr: Dictionary = DirSwing._frame(S, float(A.x))
		var M: Array = fr.M
		for bi in range(S.buildings.size()):
			var q: Array = [S.bDir[3 * bi], S.bDir[3 * bi + 1], S.bDir[3 * bi + 2]]
			if float(q[0]) * M[0] + float(q[1]) * M[1] + float(q[2]) * M[2] < 0.9995:
				continue
			var t: float = DirSwing._turnFor(DirSwing._phi(q, fr), side)
			if absf(t) >= 3.0 and absf(t) <= 90.0:
				return [bi, t]
	return []


## One heavy fell's tip, `ago` live ticks after the last small swing: whether the swing was asked, the tip cues [[what, degrees]] and the aim's
## id. With `run`, the swing is played out to its end (the seat kept up); else it's put back at rest.
func _t31tip(S: SimState, A, best: Dictionary, ago: int, run: bool = false) -> Dictionary:
	S.swing.active = false
	DirSwing._s(S, DirSwing.W_JOLT, maxi(1, DirBrawl._now(S) - ago + 1))
	S.out.fx.clear()
	var aim: Dictionary = DirSwing._tipAim(S, A, float(A.x))
	DirSwing.atFell(S, A, null, best)
	var cues: Array = []
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "swing_place" and String(e.source) == "tip":
			cues.append([String(e.text), snappedf(float(e.amount), 0.01)])
	var asked: bool = S.swing.active
	S.out.fx.clear()
	if run and asked:
		for t in range(600):
			if not S.swing.active:
				break
			S.fighters[0].hp = S.fighters[0].maxhp
			var x: float = A.x
			SimCore.step(S, [null, null, null, null, null])
			A.x = x
		S.out.fx.clear()
		S.out.feed.clear()
	S.swing.active = false
	return {"asked": asked, "cues": cues, "aimId": str(int(aim.get("id", -1))) if not aim.is_empty() else "none"}


## A building tip staged with no body (atFell's M null) turns as its sent body's landing would turn it (DirSwing.tipLanded with slot -1).
func _t31land(S: SimState) -> Dictionary:
	S.swing.active = false
	S.out.fx.clear()
	DirSwing.tipLanded(S, -1)
	var cues: Array = []
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "swing_place" and String(e.source) == "tip":
			cues.append([String(e.text), snappedf(float(e.amount), 0.01)])
	var asked: bool = S.swing.active
	S.out.fx.clear()
	return {"asked": asked, "cues": cues}


## One tip asked on the staged match (tip forced on by the caller) and run to rest: its size, the degrees each tick turned (from S.swing.left,
## so as the rate law ran it), the first tick's, the peak, the ticks before the peak (the rise) and the whole turned.
func _t31ease(S: SimState, A) -> Dictionary:
	S.swing.active = false
	DirSwing._s(S, DirSwing.W_JOLT, maxi(1, DirBrawl._now(S) - 1000 + 1))
	S.out.fx.clear()
	DirSwing.atFell(S, A, null, {})
	S.out.fx.clear()
	var steps: Array = []
	var size: float = absf(S.swing.left) if S.swing.active else 0.0
	var prev: float = size
	for t in range(600):
		if not S.swing.active:
			break
		S.fighters[0].hp = S.fighters[0].maxhp
		var x: float = A.x
		SimCore.step(S, [null, null, null, null, null])
		A.x = x
		var now: float = absf(S.swing.left) if S.swing.active else 0.0
		steps.append(snappedf(prev - now, 0.001))
		prev = now
	S.out.fx.clear()
	S.out.feed.clear()
	S.swing.active = false
	var peak: float = 0.0
	var rise: int = 0
	var turned: float = 0.0
	for i in range(steps.size()):
		turned += float(steps[i])
		if float(steps[i]) > peak + 0.0005:
			peak = float(steps[i])
			rise = i
	return {"size": size, "steps": steps, "first": float(steps[0]) if not steps.is_empty() else 0.0, "peak": peak, "rise": rise, "turned": turned}


## A rest swing asked on the staged match (rest.swing on), the lens forced `lens`: whether it was asked and its size; put back at rest after.
func _t32rest(S: SimState, A, lens: int) -> Dictionary:
	DirSwing.setLensForce(lens)
	S.swing.active = false
	DirSwing._s(S, DirSwing.W_LAST, 0)
	S.out.fx.clear()
	DirSwing.atRest(S, 600, 600)
	var deg: float = NAN
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "swing_place" and String(e.source) == "rest":
			deg = float(e.amount)
	var asked: bool = S.swing.active
	S.out.fx.clear()
	S.swing.active = false
	return {"asked": asked, "deg": deg}


## T36 (Orb's playtest of 19 December, item 15, "fighters defeated by energy blasts stay stuck in midair"; Encounter's trace,
## docs/director/fallen-midair-2026-12-19.md, found the sim sound and the hanging bodies the pane's pictures): a guard that the sim stays so.
## Seat 0 fights about 2,000 units over the ground with every attack in turn (X, Y and B's blows; with RB, a bolt, a tapped blast and a fully
## charged one), fall flight off and on. Each fall is sorted by what felled it (a blast when one of the seat's shots landed on it that tick) and
## how (dropped, sent, launched), with its height over the ground the tick before (a carried body's, at its place). Judged: each attack
## fells bodies in the air (the blasts where they are on: DirBlast.on(), as in Orb's state; main has none); no pack body
## felled, or in any state but free, stays over 40 units up for 300 ticks: each lands or goes away.
const T36_KINDS: Array = ["blow dropped", "blow sent", "blow launched", "blast dropped", "blast sent"]

func _t36() -> void:
	print("-- T36: bodies felled in the air land or go away (Orb's playtest item 15)")
	for fl in [false, true]:
		var r: Dictionary = _t36run(fl)
		var cats: Dictionary = r.cats
		var each: bool = true
		var said: Array = []
		for c in T36_KINDS:
			var v: Array = cats.get(c, [0, 0, 0.0])
			if String(c).begins_with("blast") and not DirBlast.on():
				said.append("%s: no blasts in this data" % c)
				continue
			each = each and int(v[1]) > 0
			said.append("%s %d (%d in the air, the highest %.0f up)" % [c, int(v[0]), int(v[1]), float(v[2])])
		ok(each, "T36 fall flight %s: every attack fells bodies in the air in %d ticks: %s" % ["on" if fl else "off", int(r.ticks), ", ".join(said)])
		ok(r.stuck.is_empty() and int(r.longest) < 300,
			"T36 fall flight %s: every felled body lands or goes away within 300 ticks (the longest any stayed over 40 up: %d ticks); stuck: %s" % ["on" if fl else "off", int(r.longest), str(r.stuck)])


func _t36run(fl: bool) -> Dictionary:
	var su: Dictionary = PLAYS.duplicate(true)   # the game's own seats (v2: RB with X or Y is a blast)
	su.merge({"aiLevel": "medium", "hordeFlight": fl}, true)
	var S: SimState = _horde(5, true, su)
	var cats: Dictionary = {}   # how it fell -> [falls, in the air (over 200 up), the highest]
	var was: Dictionary = {}    # body slot -> [up at the end of the last tick (phase 1 to 5, not away), its height over the ground]
	var since: Dictionary = {}  # body slot -> the tick its run of felled-and-up ticks began
	var longest: int = 0
	var stuck: Array = []
	var cyc: int = 0
	var hold: int = 0           # ticks of a charged blast's hold still to come
	var ct: int = int(DirBlast.data().heavy.chargeTicks) + 4
	var t: int = 0
	while t < 2400 and S.horde.over == 0:
		var P = S.fighters[0]
		P.hp = P.maxhp
		P.ki = 100.0
		S.fighters[1].hp = S.fighters[1].maxhp
		var i := SimIntent.new()
		i.mode = 0   # the pad sends its family every tick: the blows' own, RB (energy) only for a blast
		var M = _t36near(S)
		if hold > 0:
			hold -= 1
			i.mode = 1
			i.heavyHeld = hold > 0
		elif M != null:
			var d: float = DirBands.dist(P, M)
			if d > DirHorde.lungeReach(S) * 0.7:
				i.mx = 1.0 if SimWrap.sdx(P.x, M.x) > 0.0 else -1.0
				i.my = clampf((M.y - P.y) / 400.0, -1.0, 1.0)
			if d <= DirHorde.lungeReach(S) and t % 15 == 0:
				var n: int = cyc % 7   # X, Y, B; with RB a bolt, a tapped blast, a bolt, a charged blast (bolts twice: a bolt fells only as a light does)
				cyc += 1
				if n == 0:
					i.light = true
				elif n == 1:
					i.heavy = true
				elif n == 2:
					i.sig = true
				else:
					i.mode = 1
					i.light = n == 3 or n == 5
					i.heavy = n == 4 or n == 6
					i.heavyHeld = n == 6
					hold = ct if n == 6 else 0
		var alt: float = P.y - WorldTerrain.groundY(S, P.x, P.z)
		if alt < 1800.0:
			i.my = 1.0
		elif alt > 2400.0:
			i.my = -1.0
		SimCore.step(S, [i, SimIntent.new(), null, null, null])
		t += 1
		var shot: Dictionary = {}
		var from: Dictionary = {}   # a flight slot that took a felled body this tick -> the place it fell from (SimHorde.carry renames the tick's events)
		for e in S.out.fx:
			if e.type == "shot_hit" and String(e.outcome) == "hit":
				shot[int(e.victim)] = true
			elif e.type == "cue" and String(e.kind) == "horde_carry":
				from[int(e.actor)] = int(String(e.text))
		for e in S.out.fx:
			if e.type != "cue" or String(e.kind) != "horde_fall":
				continue
			var k: int = int(e.actor)
			var w: Array = was.get(int(from.get(k, k)), [false, 0.0])
			if not bool(w[0]):
				continue   # a felled body landing, not a fall
			var c: String = ("blast " if shot.has(k) else "blow ") + String(e.text)
			var v: Array = cats.get(c, [0, 0, 0.0])
			v[0] = int(v[0]) + 1
			if float(w[1]) > 200.0:
				v[1] = int(v[1]) + 1
			v[2] = maxf(float(v[2]), float(w[1]))
			cats[c] = v
		S.out.fx.clear()
		S.out.feed.clear()
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			var up: float = f.y - WorldTerrain.groundY(S, f.x, f.z)
			was[k] = [not f.out and f.hd.phase >= 1 and f.hd.phase <= 5, up]
			if f.out or not (f.hd.phase == 6 or f.state != "free") or up <= 40.0:
				since.erase(k)
				continue
			if not since.has(k):
				since[k] = S.tick
			longest = maxi(longest, S.tick - int(since[k]))
			if S.tick - int(since[k]) == 300:
				stuck.append("slot %d: phase %d, %s, %.0f up, rush %s" % [k, int(f.hd.phase), String(f.state), up, str(f.rush != null)])
	SimCore.dispose(S)
	return {"cats": cats, "longest": longest, "stuck": stuck, "ticks": t}


func _t36near(S: SimState):
	var a = S.fighters[0]
	var best = null
	var bd: float = 1.0e30
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out or f.hd.phase < 1 or f.hd.phase > 5:
			continue
		var d: float = absf(SimWrap.sdx(a.x, f.x)) + absf(f.y - a.y) * 0.5
		if d < bd:
			bd = d
			best = f
	return best



## T37: section 3's knock on staged bodies 12 bh up (worth 100, so nothing falls). Each case presses once and reads the knock at its cue: the line
## from the seat to the body there, and where the body is sent.
func _t37() -> void:
	print("-- T37: every blow has a line (rulings-2026-12-20 section 3): the knock, its turn and cone, the height kept; off, as before")
	var kc: Dictionary = SimHorde.data().knock
	var cases: Array = [["X, a light", [2.0, 0.0], "x", 0, float(kc.riseDeg), "light"], ["Y, a medium", [2.0, 0.0], "y", 0, float(kc.riseDeg), "medium"],
		["B, a heavy", [2.0, 0.0], "b", 0, float(kc.riseDeg), "heavy"], ["the stick up", [2.0, 2.0], "s", SimStrikeRead.UP, float(kc.stickDeg.up), "medium"],
		["the stick down", [2.0, -2.0], "s", SimStrikeRead.DOWN, -float(kc.stickDeg.down), "medium"], ["the stick toward", [2.0, 0.0], "s", SimStrikeRead.RIGHT, 0.0, "medium"],
		["a bolt", [4.0, 0.0], "bolt", 0, float(kc.riseDeg), "light"], ["the stick down on a standing body", [2.0, -2.0], "s", SimStrikeRead.DOWN, 0.0, "medium", true]]
	var was: bool = bool(kc.alongGround)
	kc["alongGround"] = true   # (its own switch, off in the data: every row here asks the rule itself, the controls turn it off)
	for c in cases:
		var r: Dictionary = _t37case(c, true)
		var want: float = float(c[4])
		var d: float = float(kc.bh[String(r.weight) if String(r.weight) != "" else String(c[5])]) * BHU   # (the weight it landed as: from the middle band the stick's is the light lunge on main)
		if c.size() > 6 and bool(c[6]):   # standing: along the ground the whole way, its feet on the floor on every tick
			ok(_t37follows(r, d), "T37 knock on, %s: %s" % [String(c[0]), _t37said(r, d)])
			continue
		ok(bool(r.knocked) and bool(r.away) and absf(float(r.turn) - want) < 0.5 and absf(float(r.dist) - d) < 0.5 and float(r.sink) > -1.0,
			"T37 knock on, %s: landed as a %s, sent %.1f (the data's %.1f) away along the line (%s) at a rise of %.1f deg (want %.1f); through its reel it never sank below where it was knocked to (%.1f)" % [String(c[0]), String(r.weight), float(r.dist), d, str(r.away), float(r.turn), want, float(r.sink)])
	var down: Array = ["the stick down on a standing body at a dip", [2.0, -2.0], "s", SimStrikeRead.DOWN, 0.0, "medium", true, "dip"]
	var want9: float = float(kc.bh["medium"]) * BHU
	DirHorde.setChargeForce(1)   # (these four are the medium's: with the charge off a flick from the middle band is the light lunge, stick.json lungeLight, and slides a light's length)
	var dip: Dictionary = _t37case(down, true)
	if _t37dug(dip, String(down[0])):
		ok(String(dip.weight) == "medium" and _t37follows(dip, want9) and float(dip.fall) > 4.0, "T37 knock on, %s: %s" % [String(down[0]), _t37said(dip, want9)])
	kc["alongGround"] = false
	var was9: Dictionary = _t37case(down, true)
	kc["alongGround"] = true
	if _t37dug(was9, "the control at the dip"):
		ok(String(was9.weight) == "medium" and bool(was9.knocked) and float(was9.feet) > 0.5, "T37, the control: at the same dip, straight and level as it was, its feet leave the floor (%s)" % _t37said(was9, want9))
	down[0] = "the stick down on a standing body at an edge"
	var edge: float = float(kc.edgeBh)
	kc["edgeBh"] = maxf(0.001, 0.9 * float(dip.ahead) / BHU)   # (no ground made by a crater falls a whole body height within half a body's width: the same dip, with the number a little under the most it falls there)
	var over9: Dictionary = _t37case(down, true)
	kc["alongGround"] = false
	var stays: Dictionary = _t37case(down, true)
	kc["alongGround"] = true
	kc["edgeBh"] = edge
	DirHorde.setChargeForce(-1)
	if _t37dug(over9, String(down[0])):
		ok(String(over9.weight) == "medium" and bool(over9.knocked) and bool(over9.dropped) and float(over9.feet) < 0.5, "T37 knock on, %s (edgeBh %.3f for this row): it lets go and falls, its feet on the floor until then (%s)" % [String(down[0]), maxf(0.001, 0.9 * float(dip.ahead) / BHU), _t37said(over9, want9)])
	if _t37dug(stays, "the control at the edge"):
		ok(String(stays.weight) == "medium" and bool(stays.knocked) and not bool(stays.dropped), "T37, the control: at the same edge, as it was, it never lets go (%s)" % _t37said(stays, want9))
	for q in [["X", "x", "light"], ["Y", "y", "medium"], ["B", "b", "heavy"]]:   # Game Design, 28 December: a face button slides a standing body too
		for on in ["level", "slope"]:
			var f9: Array = ["%s on a standing body, %s" % [String(q[0]), "level ground" if on == "level" else "a slope"], [2.0, 0.0], String(q[1]), 0, 0.0, String(q[2]), true, on]
			kc["alongGround"] = true
			var a9: Dictionary = _t37case(f9, true)
			kc["alongGround"] = false
			var b9: Dictionary = _t37case(f9, true)
			kc["alongGround"] = true
			var d9: float = float(kc.bh[String(a9.weight) if String(a9.weight) != "" else String(q[2])]) * BHU
			if _t37dug(a9, String(f9[0])):
				ok(_t37follows(a9, d9) and (float(a9.fall) < 1.5 if on == "level" else float(a9.fall) > 0.05 * d9), "T37 knock on, %s: %s" % [String(f9[0]), _t37said(a9, d9)])
			if _t37dug(b9, "the control, " + String(f9[0])):
				ok(bool(b9.knocked) and float(b9.feet) > 0.5, "T37, the control: %s with its 8 degrees back, its feet leave the floor (%s)" % [String(f9[0]), _t37said(b9, d9)])
	var shot9: Dictionary = _t37case(["a bolt on a standing body", [4.0, 0.0], "bolt", 0, 0.0, "light", true, "level"], true)
	ok(bool(shot9.knocked) and absf(float(shot9.turn) - float(kc.riseDeg)) < 0.5 and float(shot9.feet) > 0.5, "T37 knock on, a bolt on a standing body isn't one of these: it still rises, by %.1f deg (want %.1f; %s)" % [float(shot9.turn), float(kc.riseDeg), _t37said(shot9, float(kc.bh["light"]) * BHU)])
	kc["alongGround"] = was
	var off: Dictionary = _t37case(cases[0], false)
	ok(not bool(off.knocked) and bool(off.landed) and absf(float(off.moved)) < 0.5, "T37 knock off (the control): the light lands, nothing is sent, it reels where it stood (moved %.2f through its reel)" % float(off.moved))


## A dug row's own stage: red in its own words where the crater left nothing to slide down, and then the fight isn't judged. A row on ground that isn't dug always passes here.
func _t37dug(r: Dictionary, name: String) -> bool:
	if String(r.nodip) != "":
		ok(false, "T37 the stage, %s: %s" % [name, String(r.nodip)])
	return String(r.nodip) == ""


var _t37sites: Dictionary = {}   # a dug row's place, tried out once: {x: the body's before the dig, nodip: why there is none}


## Where a dug row plays: up to 8 places of level ground, each dug in a match of its own and its floor read, until one goes down as far as the row needs.
func _t37site(c: Array) -> Dictionary:
	var go: float = float(SimHorde.data().knock.bh[String(c[5])]) * BHU
	var asks: float = _t37asks(c, go)
	var tried: Array = []
	var said: Array = []
	var x: float = NAN
	while tried.size() < 8:
		var S: SimState = _stage([[float(c[1][0]), float(c[1][1]), 1]])
		var M = S.fighters[SimHorde.seats]
		if is_nan(x):
			x = M.x
		var to: float = _t37even(S, M, 160.0 + absf(float(c[1][0])) * BHU, 160.0 + go + SimDepth.rx, tried)   # (all it uses: 160 units of looking for the best stretch, the slide, half a body ahead)
		if is_nan(to):
			SimCore.dispose(S)
			break
		M.x = SimWrap.wrap(M.x + to)
		x = M.x
		tried.append(x)
		var dug: bool = WorldCrater.dig(S, SimWrap.wrap(x + 1.5 * BHU), WorldCrater.powerupEnergy(4.0), M, "powerup") != null
		var falls: float = float(_t37fall(S, M, go)[1])
		said.append("x %.0f %s, %.1f down" % [x, "dug" if dug else "NOT dug (the dig was refused)", falls])
		SimCore.dispose(S)
		if falls >= asks:
			print("  T37 stage, a %s for a %s: place %d is the one (the row needs %.1f): %s" % [String(c[7]), String(c[5]), tried.size(), asks, "; ".join(said)])
			return {"x": x, "nodip": ""}
	print("  T37 stage, a %s for a %s: none of %d places (the row needs %.1f): %s" % [String(c[7]), String(c[5]), tried.size(), asks, "; ".join(said)])
	return {"x": x, "nodip": "no dip here: none of %d places tried goes down as far as the row needs (%.1f): %s" % [tried.size(), asks, "; ".join(said)]}


## What a dug row needs its floor to fall over the slide: a tenth more than it asks of the slide itself.
func _t37asks(c: Array, go: float) -> float:
	return 1.1 * (4.0 if String(c[7]) == "dip" else 0.05 * go)


## The stretch of go units within 160 of M that falls most along the line: [how far off, how much].
func _t37fall(S: SimState, M, go: float) -> Array:
	var best: Array = [0.0, -INF]
	for k in range(41):
		var sh: float = 8.0 * float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)
		var low: float = SimFighter.floorFor(S, M, SimWrap.wrap(M.x + sh), M.z) - SimFighter.floorFor(S, M, SimWrap.wrap(M.x + sh + go), M.z)
		if low > float(best[1]):
			best = [sh, low]
	return best


## How far along the line the nearest stretch is that a row can dig in: dry, no building on it, from back units behind M to ahead units before it no step over 1.5 units a column (32),
## and its end no more than one such step higher than its start. Nowhere: the same with a tenth of a body height a column. NAN: none at all.
func _t37even(S: SimState, M, back: float, ahead: float, tried: Array = []) -> float:
	for tol in [1.5, 0.1 * BHU]:
		for k in range(6001):
			var sh: float = 8.0 * float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)
			var from: float = SimWrap.wrap(M.x + sh - back)
			if tried.any(func(q): return absf(SimWrap.sdx(float(q), SimWrap.wrap(M.x + sh))) < 1500.0):   # (a crater's radius from one that was no good)
				continue
			var h0: float = SimFighter.floorFor(S, M, from, M.z)
			var was: float = h0
			var even: bool = true
			var w: float = 0.0
			while even and w <= back + ahead:
				var x: float = SimWrap.wrap(from + w)
				var h: float = SimFighter.floorFor(S, M, x, M.z)
				even = absf(h - was) <= float(tol) and absf(h - WorldTerrain.groundY(S, x, M.z)) < 0.01
				was = h
				w += SimConst.COL
			if even and was <= h0 + float(tol) and DirWalls._firstIn(S, from, h0, SimWrap.wrap(from + back + ahead), was, 0.0, M.z) > 1.0:
				return sh
	return NAN


func _t37follows(r: Dictionary, d: float) -> bool:
	return bool(r.knocked) and bool(r.away) and not bool(r.dropped) and int(r.steps) > 0 and float(r.feet) < 0.5 and absf(float(r.along) - d) < 0.5


func _t37said(r: Dictionary, d: float) -> String:
	return "landed as a %s, slid %.1f along the ground in %d ticks (the data's %.1f), away along the line (%s), its feet at most %.2f from the floor, the floor %.1f lower at the lowest, let go %s" % [String(r.weight), float(r.along), int(r.steps), d, str(r.away), float(r.feet), float(r.fall), str(r.dropped)]


func _t37case(c: Array, on: bool) -> Dictionary:
	DirHorde.setKnockForce(1 if on else 0)
	var off: Array = c[1]
	var S: SimState = _stage([[float(off[0]), float(off[1]), 1]])
	var M = S.fighters[SimHorde.seats]
	M.hd.worth = 100.0
	var nodip: String = ""
	if c.size() > 6 and bool(c[6]):
		if c.size() > 7 and String(c[7]) != "level":
			var key9: String = "%s %s %s" % [String(c[7]), String(c[5]), str(off)]
			if not _t37sites.has(key9):
				_t37sites[key9] = _t37site(c)
			nodip = String(_t37sites[key9].nodip)
			var to: float = SimWrap.sdx(M.x, float(_t37sites[key9].x))
			M.x = SimWrap.wrap(M.x + to)
			S.fighters[0].x = SimWrap.wrap(S.fighters[0].x + to)
			WorldCrater.dig(S, SimWrap.wrap(M.x + 1.5 * BHU), WorldCrater.powerupEnergy(4.0), M, "powerup")   # a dip where it's going
		if c.size() > 7 and String(c[7]) in ["level", "slope", "dip"]:
			var go9: float = float(SimHorde.data().knock.bh[String(c[5])]) * BHU
			var best9: float = -INF
			var at9: float = 0.0
			var flat9: bool = String(c[7]) == "level"
			for k in range(3001 if flat9 else 0):   # the nearest level ground, from the player's place to the slide's end, with no building on it
				var sh: float = 8.0 * float((k + 1) / 2) * (1.0 if k % 2 == 1 else -1.0)
				var h9: float = SimFighter.floorFor(S, M, SimWrap.wrap(M.x + sh), M.z)
				if flat9:
					var even: bool = absf(h9 - WorldTerrain.groundY(S, SimWrap.wrap(M.x + sh), M.z)) < 0.01   # (dry)
					for w9 in [-float(off[0]) * BHU, -0.5 * float(off[0]) * BHU, 0.5 * go9, go9]:
						even = even and absf(SimFighter.floorFor(S, M, SimWrap.wrap(M.x + sh + float(w9)), M.z) - h9) < 1.0
					if even and DirWalls._firstIn(S, SimWrap.wrap(M.x + sh - float(off[0]) * BHU), h9, SimWrap.wrap(M.x + sh + go9 + BHU), h9, 0.0, M.z) > 1.0:
						at9 = sh
						break
			if not flat9:   # or, in the crater, the stretch that falls most (the dip's near side)
				var fall9: Array = _t37fall(S, M, go9)
				at9 = float(fall9[0])
				best9 = float(fall9[1])
				var asks9: float = _t37asks(c, go9)
				if nodip == "" and best9 < asks9:
					nodip = "no dip here: at x %.0f the floor goes %.1f down along the line over the slide's %.1f units, and the row needs %.1f" % [SimWrap.wrap(M.x + at9), best9, go9, asks9]
				print("  T37 stage, %s: x %.0f, the floor goes %.1f down over %.1f units (the row needs %.1f)" % [String(c[0]), SimWrap.wrap(M.x + at9), best9, go9, asks9])
			M.x = SimWrap.wrap(M.x + at9)
			S.fighters[0].x = SimWrap.wrap(S.fighters[0].x + at9)
		M.y = SimFighter.floorFor(S, M, M.x, M.z)   # standing on the ground: the down slides it along it (Combat)
		S.fighters[0].y = M.y + 2.0 * BHU if String(c[2]) == "s" else maxf(M.y, SimFighter.floorFor(S, S.fighters[0], S.fighters[0].x, S.fighters[0].z))
	_aim(S, SimHorde.seats)
	var r := {"knocked": false, "landed": false, "turn": 0.0, "dist": 0.0, "sink": INF, "moved": 0.0, "weight": "", "away": false, "flat": 0.0}
	r.merge({"along": 0.0, "feet": 0.0, "fall": 0.0, "steps": 0, "dropped": false, "ahead": 0.0, "nodip": nodip})
	var gx: float = M.x
	var gy: float = M.y
	var g0: float = M.y
	var sliding: bool = false
	var lx0: float = NAN
	var ly0: float = NAN
	var i := SimIntent.new()
	i.mode = 0
	var what: String = String(c[2])
	if what == "x":
		i.light = true
	elif what == "y":
		i.heavy = true
	elif what == "b":
		i.sig = true
	elif what == "bolt":
		i.mode = 1
		i.light = true
	else:
		i.rsStart = true
		i.rsHeld = true
		i.rsDir = int(c[3])
	var A = S.fighters[0]
	var x0: float = M.x
	var y0: float = M.y
	var yk: float = NAN
	for t in range(90):
		var ii: SimIntent = i if t == 0 else SimIntent.new()
		if what == "s" and t == 1:
			ii = SimIntent.new()
			ii.rsRelease = true
			ii.rsDir = int(c[3])
		S.fighters[0].hp = S.fighters[0].maxhp
		S.fighters[0].ki = 100.0
		SimCore.step(S, [ii, null, null, null, null])
		if sliding and M.state == "dropped":
			r.dropped = true
			sliding = false
		if sliding:   # (it has moved: how far along the ground, and where its feet are)
			var gone: float = SimDetMath.hypot(SimWrap.sdx(gx, M.x), M.y - gy)
			r.along = float(r.along) + gone
			r.steps = int(r.steps) + 1
			var under: float = SimFighter.floorFor(S, M, M.x, M.z)
			r.feet = maxf(float(r.feet), absf(M.y - under))
			r.fall = maxf(float(r.fall), g0 - under)
			if M.rush != null and absf(SimWrap.sdx(M.x, M.rush.px)) > 0.01:   # (it goes on from here: how much lower the ground half its width ahead is, what the edge asks)
				r.ahead = maxf(float(r.ahead), under - SimFighter.floorFor(S, M, SimWrap.wrap(M.x + signf(SimWrap.sdx(gx, M.x)) * SimDepth.rx), M.z))
			sliding = M.rush != null
		elif int(r.steps) > 0 and not bool(r.dropped) and M.hd.phase == 5:   # it reels where the slide took it: its feet are still on the floor
			r.feet = maxf(float(r.feet), absf(M.y - SimFighter.floorFor(S, M, M.x, M.z)))
		gx = M.x
		gy = M.y
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_knock" and int(e.actor) == SimHorde.seats and not bool(r.knocked):
				r.knocked = true
				var lx: float = SimWrap.sdx(A.x, M.x)
				var ly: float = M.y - A.y
				var go = M.rush   # (none: at an edge it has let go in the same tick)
				var kx: float = SimWrap.sdx(M.x, go.px) if go != null else signf(lx)
				var ky: float = go.py - M.y if go != null else 0.0
				r.dist = sqrt(kx * kx + ky * ky)
				r.turn = atan2(ky, absf(kx)) * 180.0 / PI   # its rise, from level
				r.away = signf(kx) == signf(lx)   # away from the attacker, along the line
				r.flat = absf(kx)
				r.weight = String(e.text)
				yk = go.py if go != null else M.y
				sliding = c.size() > 6 and bool(c[6])
			if e.type == "cue" and String(e.kind) == "horde_blow" and int(e.actor) == 0 and String(e.text) == "land":
				r.landed = true
			if e.type == "damage" and int(e.victim) == SimHorde.seats and not bool(r.landed):
				r.landed = true
				lx0 = M.x
				ly0 = M.y
		S.out.fx.clear()
		S.out.feed.clear()
		if M.hd.phase != 5:
			break   # the reel is over: back to the crowd, it circles to its place
		if not is_nan(yk) and M.rush == null:
			r.sink = minf(float(r.sink), M.y - yk)
		if not is_nan(lx0):
			r.moved = maxf(float(r.moved), SimDetMath.hypot(SimWrap.sdx(lx0, M.x), M.y - ly0))
	if is_nan(yk):
		r.sink = 0.0
	SimCore.dispose(S)
	DirHorde.setKnockForce(-1)
	return r


## T38: section 1's toughness by wave, and the bruiser's guard.
func _t38() -> void:
	print("-- T38: tougher by wave and the bruiser's guard (rulings-2026-12-20 section 1); off, as before")
	var t: Dictionary = SimHorde.data().toughByWave
	DirHorde.setToughForce(1)
	var S: SimState = _horde(5, true)
	var rows: Array = []
	var good: bool = true
	for kind in [1, 3, 2]:
		var nm: String = SimHorde.KINDS[kind]
		var line: Array = []
		for wv in [1, 2, 6, 11, 12]:
			S.horde.wave = wv
			var got: float = DirHorde._arriveWorth(S, kind, SimHorde.packCfg(kind))
			var want: float = float(t.worth[nm]) * minf(1.0 + float(t.perWave) * float(wv - 1), float(t.maxMul)) * float(t.twoMul)   # (two seats: x twoMul)
			good = good and absf(got - want) < 1.0e-9
			line.append("w%d %.1f" % [wv, got])
		rows.append(nm + " " + " ".join(line))
	ok(good, "T38 toughness on, two seats (x twoMul %.2f): %s; capped at x%.1f" % [float(t.twoMul), "; ".join(rows), float(t.maxMul)])
	DirHorde.setToughForce(0)
	S.horde.wave = 6
	ok(DirHorde._arriveWorth(S, 1, SimHorde.packCfg(1)) == float(SimHorde.packCfg(1).worth) * (float(SimHorde.data().pack.twoPlayers.toughMul)), "T38 toughness off (the control): the kind's worth as before, whatever the wave (%.1f)" % DirHorde._arriveWorth(S, 1, SimHorde.packCfg(1)))
	SimCore.dispose(S)
	# a real arrival with it on: the first wave's bodies come in at the table's first column
	DirHorde.setToughForce(1)
	var H: SimState = _horde(5, true)
	var seen: Dictionary = {}
	for k in range(600):
		SimCore.step(H, [SimIntent.new(), SimIntent.new(), null, null, null])
		H.out.fx.clear()
		for j in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = H.fighters[j]
			if not f.out and f.hd.phase == 1 and not seen.has(j):
				seen[j] = [SimHorde.KINDS[f.hd.kind], f.hd.worth]
	var arrived: bool = not seen.is_empty()
	for j in seen:
		arrived = arrived and absf(float(seen[j][1]) - float(t.worth[String(seen[j][0])]) * float(t.twoMul)) < 1.0e-9   # (two seats)
	ok(arrived, "T38 the first wave, two seats, arrives at the table's first column x twoMul: %s" % str(seen.values()))
	SimCore.dispose(H)
	# the guard's rule (DirHorde._guardShare): a bruiser facing the blow's side, guard.fromWave on, not winding up, a blow not heavy
	var gw: int = int(t.guard.fromWave)
	var Sg: SimState = _stage([[2.0, 0.0, 2]])
	var A = Sg.fighters[0]
	var B = Sg.fighters[SimHorde.seats]
	var rule: Array = []
	var ay: float = A.y
	for cs in [["from in front", gw, -1.0, false, 5, t.guard.share, 0.0], ["from behind", gw, 1.0, false, 5, 1.0, 0.0], ["a heavy from in front", gw, -1.0, true, 5, 1.0, 0.0],
			["from in front a wave before", gw - 1, -1.0, false, 5, 1.0, 0.0], ["from in front, winding up", gw, -1.0, false, 3, 1.0, 0.0],
			["from in front 50 deg above", gw, -1.0, false, 5, t.guard.share, 50.0], ["from in front 70 deg above", gw, -1.0, false, 5, 1.0, 70.0]]:
		Sg.horde.wave = int(cs[1])
		B.face = float(cs[2])
		B.hd.phase = int(cs[4])
		A.y = B.y + absf(SimWrap.sdx(B.x, A.x)) * tan(deg_to_rad(float(cs[6])))   # (frontDeg is Combat's 60)
		var got: float = DirHorde._guardShare(Sg, A, B, bool(cs[3]))
		rule.append([String(cs[0]), got, absf(got - float(cs[5])) < 1.0e-9])
	B.hd.phase = 5
	A.y = ay
	var allRule: bool = true
	for x in rule:
		allRule = allRule and bool(x[2])
	ok(allRule, "T38 the guard's rule (on, from wave %d at %.1f): %s" % [int(t.guard.fromWave), float(t.guard.share), str(rule)])
	SimCore.dispose(Sg)
	# one real blow from in front (a pack body faces its mark): X spends half a light, said
	var Sr: SimState = _stage([[2.0, 0.0, 2]])
	Sr.horde.wave = int(t.guard.fromWave)
	var Br = Sr.fighters[SimHorde.seats]
	Br.hd.worth = 100.0
	_aim(Sr, SimHorde.seats)
	var ix := SimIntent.new()
	ix.mode = 0
	ix.light = true
	var guarded: bool = false
	var kindGuard: bool = false
	for k in range(60):
		Sr.fighters[0].hp = Sr.fighters[0].maxhp
		SimCore.step(Sr, [ix if k == 0 else SimIntent.new(), null, null, null, null])
		for e in Sr.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_guard":
				guarded = true
			if e.type == "damage" and int(e.victim) == SimHorde.seats and String(e.kind) == "guard":
				kindGuard = true
		Sr.out.fx.clear()
		Sr.out.feed.clear()
	var lw: float = float(SimHorde.data().blow.worth.light)
	ok(guarded and kindGuard and absf((100.0 - Br.hd.worth) - lw * float(t.guard.share)) < 1.0e-9 and DirHorde.guardUp(Sr, Br), "T38 a real light from in front of a wave-%d bruiser spends %.2f (half of %.0f), guarded and said (%s), a hit of kind guard (%s), and guardUp reads it (%s)" % [int(t.guard.fromWave), 100.0 - Br.hd.worth, lw, str(guarded), str(kindGuard), str(DirHorde.guardUp(Sr, Br))])
	SimCore.dispose(Sr)
	DirHorde.setToughForce(-1)


## T50: harder for two (Game Design, rulings-2026-12-20 section 2a, 27 December). Each run is staged at the same tick of the same match, so its
## blows differ by the run's length alone.
func _t50() -> void:
	print("-- T50: harder for two: a short run's pack blows, and the guard in its last wave (rulings-2026-12-20 section 2a)")
	var d: Dictionary = SimHorde.data()
	var by: Array = d.pack.twoPlayers.damageByWaves
	var was: bool = bool(d.play.hostWaves)
	DirHorde.setToughForce(1)
	d.play.hostWaves = false
	var plain: Array = _t50blows(2, true)   # the host's waves off: the list's own eight, so the plain blow
	d.play.hostWaves = true
	var good: bool = float(plain[0]) > 0.0
	var said: Array = []
	for n in [1, 2, 3, 4, 5, 8, 12]:
		var got: float = float(_t50blows(n, true)[0]) / maxf(float(plain[0]), 1.0e-9)
		good = good and absf(got - (float(by[n - 1]) if n <= by.size() else 1.0)) < 1.0e-6
		said.append("%d: x%.2f" % [n, got])
	ok(good, "T50 two players, both up: a pack blow by the run's waves (the plain blow takes %.1f): %s" % [float(plain[0]), ", ".join(said)])
	var one: Array = []
	for n in [1, 2, 3, 4]:
		one.append(float(_t50blows(n, false)[0]))
	ok(float(one[0]) > 0.0 and one.all(func(q): return absf(float(q) - float(one[3])) < 1.0e-9), "T50 one player: the same blow whatever the run's waves: %s" % str(one))
	var a: Array = _t50blows(2, true)
	ok(absf(float(a[0]) - float(by[1]) * float(plain[0])) < 1.0e-6 and absf(float(a[1]) - float(plain[1])) < 1.0e-6 and int(a[3]) == 0,
		"T50 a run of two waves: a blow takes %.1f, and the next one on the very tick the partner goes down %.1f (the plain run's %.1f), before the wave turns to one player's (lone %d)" % [a[0], a[1], plain[1], a[3]])
	ok(absf(float(a[2]) - float(plain[2])) < 1.0e-6 and int(a[4]) == 1, "T50 ... and the tick after, with the wave one player's (lone %d): %.1f (the plain run's %.1f)" % [a[4], a[2], plain[2]])
	var S: SimState = _stage([[2.0, 0.0, 2]], 1.0, true, {"waves": 2})
	var up: Array = []
	for wv in [1, 2]:
		S.horde.wave = wv
		up.append(DirHorde.guardUp(S, S.fighters[SimHorde.seats]))
	ok(DirHorde.runCount(S) == 2 and up == [false, true], "T50 a run of %d waves: a bruiser's guard is up in wave 1 and 2: %s" % [DirHorde.runCount(S), str(up)])
	SimCore.dispose(S)
	d.play.hostWaves = was
	DirHorde.setToughForce(-1)


## Seat 0's body lost to three pack blows in a run of n waves: with everyone up; the partner down on that same tick; and a tick later. Then the
## run's lone at the second and at the third.
func _t50blows(n: int, two: bool) -> Array:
	var S: SimState = _stage([[1.0, 0.0, 1], [1.0, 0.3, 1], [1.0, -0.3, 1]], 1.0, two, {"waves": n})
	var P = S.fighters[0]
	var out: Array = []
	var lone: Array = []
	for q in range(3):
		var f = S.fighters[SimHorde.seats + q]
		if q == 1 and two:
			DirHorde._down(S, S.fighters[1])
		if q == 2:
			SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		f.x = SimWrap.wrap(P.x + BHU)
		f.y = P.y
		f.face = -1.0
		P.face = 1.0
		P.hp = P.maxhp
		lone.append(S.horde.lone)
		DirHorde._strike(S, f)
		out.append(P.maxhp - P.hp)
	SimCore.dispose(S)
	return out + [lone[1], lone[2]]


## T39: the juggle's piece picker (DirHorde.jugPiece) over Combat's four pools, for each fighter's pools.
func _t39() -> void:
	print("-- T39: the juggle's piece picker never repeats one of a seat's last two pieces on a body (Combat's hard rule)")
	var pools: Dictionary = DirRecipe.rec().pools
	var shape: Array = []
	var shaped: bool = true
	for who in ["protagonist", "rival", "reference"]:
		var p: Dictionary = pools.get(who, {})
		var air: Array = p.get("brawl.juggle.air", [])
		var gr: Array = p.get("brawl.juggle.ground", [])
		var ids: Dictionary = {}
		for row in air + gr:
			ids[String(row.id)] = true
		var apart: bool = true
		for key in ["brawl.slam", "brawl.slam.down"]:
			for row in p.get(key, []):
				apart = apart and not ids.has(String(row.id))
		var ok_: bool = air.size() >= 3 and gr.size() >= 3 and (p.get("brawl.slam", []) as Array).size() >= 2 and (p.get("brawl.slam.down", []) as Array).size() >= 2 and apart
		shaped = shaped and ok_
		shape.append("%s air %d ground %d slams %d/%d apart %s" % [who, air.size(), gr.size(), (p.get("brawl.slam", []) as Array).size(), (p.get("brawl.slam.down", []) as Array).size(), str(apart)])
	ok(shaped, "T39 the pools are shaped so the picker can't come up empty: %s" % "; ".join(shape))
	var picks: int = 0
	var bad: Array = []
	var firstSlam: Array = [0, 0]
	for who in ["PROTAGONIST", "RIVAL", "REFERENCE"]:
		var S: SimState = _horde(5, true)
		var seats: Array = [S.fighters[0], S.fighters[1]]
		var ids0: Array = [String(seats[0].id), String(seats[1].id)]
		seats[0].id = who
		seats[1].id = who
		var p: Dictionary = pools.get(DirRecipe.poolKey(seats[0]), {})
		for body in range(40):
			var M = S.fighters[SimHorde.seats + body % SimHorde.places]
			for q in range(4):
				DirHorde._ts(M, DirHorde.T_JP + q, 0)   # a fresh body: no history (each body is broken once)
			var hist: Array = [[], []]
			var n: int = 1 + (body * 7) % 6
			var ground: bool = body % 3 == 0
			for j in range(n + 4):
				var s: int = (body + j * 3 + (j * j) % 5) % 2   # the two seats take turns, unevenly (the pinball)
				var pool: String = "brawl.juggle.air"
				if j >= n:
					pool = "brawl.juggle.ground" if ground and j < n + 3 else ("brawl.slam" if body % 2 == 0 else "brawl.slam.down")
				var charged: bool = body % 4 == 1
				S.tick += 1
				var id: String = DirHorde.jugPiece(S, seats[s], M, pool, charged)
				picks += 1
				var h: Array = hist[s]
				if id == "" or h.slice(maxi(0, h.size() - 2)).has(id):
					bad.append("%s body %d seat %d %s: %s after %s" % [who, body, s, pool, id, str(h.slice(maxi(0, h.size() - 2)))])
				h.append(id)
				if pool.begins_with("brawl.slam"):
					var want: String = String(p[pool][1 if charged and (p[pool] as Array).size() > 1 else 0].id)
					firstSlam[0] = int(firstSlam[0]) + 1
					if id == want:
						firstSlam[1] = int(firstSlam[1]) + 1
					break   # a slam is the finish
		seats[0].id = ids0[0]
		seats[1].id = ids0[1]
		SimCore.dispose(S)
	ok(bad.is_empty() and picks > 300, "T39 %d picks over 120 bodies, two seats taking turns: none empty, none one of that seat's last two on that body (%s)" % [picks, str(bad.slice(0, 3))])
	ok(int(firstSlam[1]) == int(firstSlam[0]), "T39 the slam takes Animation's pick first (the first piece, the second when charged): %d of %d" % [int(firstSlam[1]), int(firstSlam[0])])



## T40's press: seat 0 throws w (1 X, 2 Y, 3 B) at the body in slot k, aimed; the events of the ticks until its blow lands (at most 90).
func _t40press(S: SimState, k: int, w: int) -> Array:
	_aim(S, k)
	S.horde.mark[0] = k
	var i := SimIntent.new()
	i.mode = 0
	if w == 1:
		i.light = true
	elif w == 2:
		i.heavy = true
	else:
		i.sig = true
	var ev: Array = []
	for t in range(90):
		S.fighters[0].hp = S.fighters[0].maxhp
		S.fighters[0].ki = 100.0
		SimCore.step(S, [i if t == 0 else SimIntent.new(), null, null, null, null])
		ev.append_array(S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		if t > 0 and S.fighters[0].hd.at == 0:
			break
	return ev


func _t40cue(ev: Array, kind: String) -> Array:
	var out: Array = []
	for e in ev:
		if e.type == "cue" and String(e.kind) == kind:
			out.append([String(e.text), String(e.source), int(e.attacker), int(e.actor)])
	return out


## The broken body now (it may have moved to a flight slot): its slot, or -1.
func _t40body(S: SimState) -> int:
	for k in range(SimHorde.seats, S.fighters.size()):
		if DirHorde.broken(S.fighters[k]):
			return k
	return -1


func _t40() -> void:
	print("-- T40: the break, the juggle, the slam, the ground window and down (rulings-2026-12-20 section 2, the juggle on)")
	var c: Dictionary = SimHorde.data().juggle
	# (a) the break by a light in the air: the table's send, said, the seat's slot on the cue
	var S: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
	var k0: int = SimHorde.seats
	var up0: int = S.horde.up
	var ev: Array = _t40press(S, k0, 1)
	var br: Array = _t40cue(ev, "horde_break")
	var k: int = _t40body(S)
	var M = S.fighters[k] if k >= 0 else null
	var ang: float = rad_to_deg(atan2(M.jug.vy, absf(M.jug.vx))) if M != null and M.jug != null else -1.0
	var spd: float = SimDetMath.hypot(M.jug.vx, M.jug.vy) if M != null and M.jug != null else -1.0
	var want0: float = DirHorde._sendSpeed(float(c.send.light.bh), float(c.send.light.riseDeg))
	ok(br.size() == 1 and br[0][0] == "light" and int(br[0][2]) == 0 and M != null and M.state == "juggled" and absf(ang - float(c.send.light.riseDeg)) < 0.5 and absf(spd - want0) < 0.5 and S.horde.up == up0,
		"T40 a light breaks a body in the air: horde_break %s, sent at %.1f deg and %.1f a second (the table's %.0f, and the speed that flies %.1f bh: %.1f), juggled, not yet counted felled (up %d of %d)" % [str(br), ang, spd, float(c.send.light.riseDeg), float(c.send.light.bh), want0, S.horde.up, up0])
	# (b) catches: the first whole, then 0.85 of the distance; plain sends (not rising blows), so each rises at the table's rise; each said with its count
	var counts: Array = []
	var speeds: Array = []
	var rises: Array = []
	for n in range(2):
		ev = _t40press(S, _t40body(S), 1)
		var j: Array = _t40cue(ev, "horde_juggle")
		k = _t40body(S)
		if k < 0 or j.is_empty():
			break
		M = S.fighters[k]
		counts.append(String(j[0][0]) + " " + String(j[0][1]))
		speeds.append(SimDetMath.hypot(M.jug.vx, M.jug.vy))
		rises.append(rad_to_deg(atan2(M.jug.vy, absf(M.jug.vx))))
	var w1: float = DirHorde._sendSpeed(float(c.send.light.bh), float(c.send.light.riseDeg))
	var w2: float = DirHorde._sendSpeed(float(c.send.light.bh) * float(c.rehitMul), float(c.send.light.riseDeg))
	var dec: bool = speeds.size() == 2 and absf(float(speeds[0]) - w1) < 0.5 and absf(float(speeds[1]) - w2) < 0.5
	ok(counts.size() == 2 and counts[0].begins_with("1 light/") and counts[1].begins_with("2 light/") and dec and absf(float(rises[0]) - float(c.send.light.riseDeg)) < 0.5 and absf(float(rises[1]) - float(c.send.light.riseDeg)) < 0.5,
		"T40 two catches: %s, at %s a second (the first whole, %.1f; the second 0.85 of the distance, %.1f), both rising at the table's %.0f deg (%.1f, %.1f): a plain send's arc isn't a rising blow" % [str(counts), str(speeds), w1, w2, float(c.send.light.riseDeg), float(rises[0]) if rises.size() > 0 else -99.0, float(rises[1]) if rises.size() > 1 else -99.0])
	_t40rise(c)
	# (c) B on it: the press says slam, it's driven down, horde_slam at the landing, then down and counted
	ev = _t40press(S, _t40body(S), 3)
	var start: Array = _t40cue(ev, "horde_blow")
	var said: bool = false
	for x in start:
		if x[0] == "start" and x[1] == "slam":
			said = true
	var slam: Array = []
	var down: Array = []
	for t in range(120):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		slam.append_array(_t40cue(S.out.fx, "horde_slam"))
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_fall" and String(e.text) == "down":
				down.append(int(e.actor))
		S.out.fx.clear()
		S.out.feed.clear()
		if not down.is_empty():
			break
	ok(said and slam.size() == 1 and slam[0][1] == "B" and int(slam[0][2]) == 0 and down.size() == 1 and _t40body(S) < 0 and S.horde.up == up0 - 1,
		"T40 B on it: the press says slam (%s), horde_slam %s at the landing, then down (%s) and counted felled (up %d)" % [str(said), str(slam), str(down), S.horde.up])
	SimCore.dispose(S)
	# (d) the cap: catches up to capBlows, then the next blow slams whatever it is
	var S2: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
	_t40press(S2, SimHorde.seats, 2)
	var n2: int = 0
	var capSlam: bool = false
	for i in range(int(c.capBlows) + 2):
		var kk: int = _t40body(S2)
		if kk < 0:
			break
		S2.fighters[kk].y = maxf(S2.fighters[kk].y, SimFighter.floorFor(S2, S2.fighters[kk], S2.fighters[kk].x, 0.0) + 600.0)   # (kept up, so the cap and not a landing ends it)
		var e2: Array = _t40press(S2, kk, 2)
		if not _t40cue(e2, "horde_juggle").is_empty():
			n2 += 1
		elif S2.fighters[kk].jug != null and int(S2.fighters[kk].jug.phase) == SimJuggle.SLAM:
			capSlam = true
			break
	ok(n2 == int(c.capBlows) and capSlam, "T40 the cap: %d catches (capBlows %d), then the next Y slams (%s)" % [n2, int(c.capBlows), str(capSlam)])
	SimCore.dispose(S2)
	# (e) the ground window: broken on the ground, left to lie: the window opens (horde_bounce land), three blows hop it, then down
	var S3: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
	var G = S3.fighters[SimHorde.seats]
	G.y = SimFighter.floorFor(S3, G, G.x, 0.0)
	S3.fighters[0].y = G.y + 1.0 * BHU
	var e3: Array = _t40press(S3, SimHorde.seats, 1)
	var pop: Array = _t40cue(e3, "horde_break")
	var kb: int = _t40body(S3)
	var popRise: float = rad_to_deg(atan2(S3.fighters[kb].jug.vy, absf(S3.fighters[kb].jug.vx))) if kb >= 0 and S3.fighters[kb].jug != null else -1.0
	var opened: bool = false
	var hops: int = 0
	var gdown: bool = false
	var trail: Array = []
	for t in range(400):
		var kg: int = _t40body(S3)
		if kg < 0:
			gdown = true
			break
		var B = S3.fighters[kg]
		trail.append("rush %s lastSend %d air %s jsends %d jlands %d | " % [str(B.rush != null), DirHorde._tg(B, DirHorde.T_JS) - 1, str(B.jug != null and int(B.jug.phase) == SimJuggle.AIR), int(B.jug.sends) if B.jug != null else -1, int(B.jug.lands) if B.jug != null else -1] + "t%d k%d %s j%s y%.2f floor%.2f ground%.2f vx%.1f vy%.1f k%.2f left%d reb%d contact%s" % [S3.tick, kg, B.state, str(B.jug.phase) if B.jug != null else "-", B.y, SimFighter.floorFor(S3, B, B.x, 0.0), WorldTerrain.groundY(S3, B.x, 0.0), float(B.jug.vx) if B.jug != null else 0.0, float(B.jug.vy) if B.jug != null else 0.0, float(B.jug.k) if B.jug != null else 0.0, int(B.jug.left) if B.jug != null else 0, int(B.jug.rebounds) if B.jug != null else 0, str(S3.contactOn)])
		if trail.size() > 12:
			trail.pop_front()
		if DirHorde._onGround(B) and DirHorde._jugOk(B) and hops < int(c.ground.blows) and S3.fighters[0].hd.at == 0:
			var e4: Array = _t40press(S3, kg, 1)
			for x in _t40cue(e4, "horde_bounce"):
				if x[0] == "land":
					opened = true
				else:
					hops += 1
			continue
		SimCore.step(S3, [SimIntent.new(), null, null, null, null])
		for x in _t40cue(S3.out.fx, "horde_bounce"):
			if x[0] == "land":
				opened = true
		S3.out.fx.clear()
		S3.out.feed.clear()
	_t40flat(c)
	ok(pop.size() == 1 and absf(popRise - float(c.popRiseDeg)) < 0.5 and opened and hops == int(c.ground.blows) and gdown,
		"T40 on the ground: a light pops it (%.1f deg, popRiseDeg %.0f), its landing opens the window (%s), %d hops (ground.blows %d), then down (%s)%s" % [popRise, float(c.popRiseDeg), str(opened), hops, int(c.ground.blows), str(gdown), "" if gdown else "; the last ticks: " + str(trail)])
	SimCore.dispose(S3)



## T41's pad: seat s goes at the nearest body it can hit (a broken one in reach first) and presses X, Y, B and the stick down in turn.
func _t41pad(S: SimState, s: int, t: int, mem: Dictionary) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	var a = S.fighters[s]
	var key: String = "rs%d" % s
	if mem.has(key):
		i.rsRelease = true
		i.rsDir = int(mem[key])
		mem.erase(key)
		return i
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out or not ((f.hd.phase >= 1 and f.hd.phase <= 5) or DirHorde._jugOk(f)):
			continue
		var d: float = DirBands.dist(a, f) - (2000.0 if DirHorde.broken(f) else 0.0)
		if d < bd:
			bd = d
			best = f
	if best == null:
		return i
	var dx: float = SimWrap.sdx(a.x, best.x)
	var dd: float = DirBands.dist(a, best)
	if dd > DirHorde.lungeReach(S) * 0.7:
		i.mx = 1.0 if dx > 0.0 else -1.0
		i.my = clampf((best.y - a.y) / 400.0, -1.0, 1.0)
	if dd > DirHorde.lungeReach(S) or (t + s * 5) % 10 != 0:
		return i
	var n: int = int(mem.get("n%d" % s, 0))
	mem["n%d" % s] = n + 1
	match n % 5:
		0, 3:
			i.light = true
		1:
			i.heavy = true
		2:
			i.sig = true
		4:
			i.rsStart = true
			i.rsHeld = true
			i.rsDir = SimStrikeRead.DOWN
			mem[key] = SimStrikeRead.DOWN
	return i


func _t41() -> void:
	print("-- T41: a two-seat Pile-On with the juggle on: broken bodies never strike, never outlive their wave, never pass the cap")
	var c: Dictionary = SimHorde.data().juggle
	for sd in [5, 9]:
		var su: Dictionary = PLAYS.duplicate(true)
		su.merge({"horde": true, "intro": false, "aiLevel": "medium", "juggle": true}, true)
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, su)
		var mem: Dictionary = {}
		var tally: Dictionary = {"break": 0, "juggle": 0, "slam": 0, "down": 0, "bounce": 0}
		var struck: int = 0
		var outlived: int = 0
		var overCap: int = 0
		var tooLong: int = 0
		var age: Dictionary = {}
		var wave: int = S.horde.wave
		for t in range(3600):
			if S.horde.over != 0:
				break
			for q in range(2):
				S.fighters[q].hp = S.fighters[q].maxhp
				S.fighters[q].ki = 100.0
			var was: Dictionary = {}   # the bodies broken as the tick began (one broken during it may have struck first)
			for k in range(SimHorde.seats, S.fighters.size()):
				if DirHorde.broken(S.fighters[k]):
					was[S.fighters[k]] = true
			SimCore.step(S, [_t41pad(S, 0, t, mem), _t41pad(S, 1, t, mem), null, null, null])
			for e in S.out.fx:
				if e.type != "cue":
					continue
				var kd: String = String(e.kind)
				if kd == "horde_break":
					tally.break = int(tally.break) + 1
				elif kd == "horde_juggle":
					tally.juggle = int(tally.juggle) + 1
				elif kd == "horde_slam":
					tally.slam = int(tally.slam) + 1
				elif kd == "horde_bounce":
					tally.bounce = int(tally.bounce) + 1
				elif kd == "horde_fall" and String(e.text) == "down":
					tally.down = int(tally.down) + 1
				elif (kd == "horde_wind" or kd == "horde_pack") and int(e.actor) >= SimHorde.seats and was.has(S.fighters[int(e.actor)]):
					struck += 1
			S.out.fx.clear()
			S.out.feed.clear()
			if S.horde.wave != wave:
				for k in range(SimHorde.seats, S.fighters.size()):
					if DirHorde.broken(S.fighters[k]):
						outlived += 1
				wave = S.horde.wave
			for k in range(SimHorde.seats, S.fighters.size()):
				var f = S.fighters[k]
				if DirHorde.broken(f):
					age[k] = int(age.get(k, 0)) + 1
					if int(age[k]) == 720:
						tooLong += 1
					if DirHorde._tg(f, DirHorde.T_JH) > int(c.capBlows):
						overCap += 1
				else:
					age.erase(k)
		ok(int(tally.break) > 0 and int(tally.juggle) > 0 and struck == 0 and outlived == 0 and overCap == 0 and tooLong == 0,
			"T41 seed %d, %d ticks, wave %d: %s; broken bodies that struck %d, outlived their wave %d, past the cap %d, up over 12 s %d" % [sd, S.tick, S.horde.wave, str(tally), struck, outlived, overCap, tooLong])
		SimCore.dispose(S)



## T40's flat landing (Combat): a light's send lands send.light.bh away, within 0.05 bh, in the core's hangTicks (40). Measured high in the air,
## where the body comes back down to the height it left (as it would land on flat ground), so the ground's shape can't move it.
func _t40flat(c: Dictionary) -> void:
	var S: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
	var M = S.fighters[SimHorde.seats]
	M.y = SimFighter.floorFor(S, M, M.x, M.z) + 12.0 * DirBands.BH
	var x0: float = M.x
	var y0: float = M.y
	var sp: float = DirHorde._sendSpeed(float(c.send.light.bh), float(c.send.light.riseDeg))
	var v: PackedFloat64Array = DirHorde._sendV(sp, float(c.send.light.riseDeg), 1.0)
	SimJuggle.send(S, M, v[0], v[1])
	var t0: int = S.tick
	var ticks: float = -1.0
	var d: float = NAN
	var px: float = M.x
	var py: float = M.y
	for t in range(120):
		SimCore.step(S, [SimIntent.new(), null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		if M.y < y0 and py >= y0 and S.tick - t0 > 2:
			var a: float = (py - y0) / maxf(1e-9, py - M.y)   # between the last tick and this one
			d = (SimWrap.sdx(x0, px) + a * SimWrap.sdx(px, M.x)) / DirBands.BH
			ticks = float(S.tick - t0 - 1) + a
			break
		px = M.x
		py = M.y
	ok(ticks > 0.0 and absf(d - float(c.send.light.bh)) <= 0.05 and absf(ticks - float(SimHorde.data().juggle.hangTicks)) <= 1.0,
		"T40 flat landing: a light's send (%.1f a second at %.0f deg) comes back to its height %.3f bh away (send.light.bh %.1f, within 0.05) after %.1f ticks (hangTicks %d)" % [sp, float(c.send.light.riseDeg), d, float(c.send.light.bh), ticks, int(SimHorde.data().juggle.hangTicks)])
	SimCore.dispose(S)


## T40's rising blows (GD s05): an up strike is a rising blow and a plain send isn't. On a broken body high in the air: an up strike rises
## stickUpRiseDeg; a second up strike goes along the attacker-to-body line; a plain light after it rises at the table's rise again.
func _t40rise(c: Dictionary) -> void:
	var S: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	M.y = SimFighter.floorFor(S, M, M.x, M.z) + 12.0 * DirBands.BH
	DirHorde._break(S, A, M, 1, 0)
	var up: int = SimStrikeRead.UP + 1
	var got: Array = []
	for kd in [up, up, 0]:
		S.out.fx.clear()
		DirHorde._jugHit(S, A, M, 1, kd)
		var j: Array = []
		for e in S.out.fx:
			if String(e.kind) == "horde_juggle":
				j = [String(e.text), String(e.source)]
		var lx: float = SimWrap.sdx(A.x, M.x)
		var line: float = rad_to_deg(atan2(M.y - A.y, absf(lx)))
		got.append([j, rad_to_deg(atan2(M.jug.vy, absf(M.jug.vx))), line])
	var okUp: bool = got[0][0] == ["1", "light/up"] and absf(float(got[0][1]) - float(c.stickUpRiseDeg)) < 0.5
	var okAlong: bool = got[1][0] == ["2", "light/along"] and absf(float(got[1][1]) - float(got[1][2])) < 0.5
	var okPlain: bool = got[2][0] == ["3", "light/along"] and absf(float(got[2][1]) - float(c.send.light.riseDeg)) < 0.5
	ok(okUp and okAlong and okPlain, "T40 rising blows: after a plain break, an up strike rises %.1f deg (%s, stickUpRiseDeg %.0f); a second up strike goes along the line (%s, %.1f deg, the line %.1f); a plain light then rises at %.1f (%s, the table's %.0f)" % [float(got[0][1]), str(got[0][0]), float(c.stickUpRiseDeg), str(got[1][0]), float(got[1][1]), float(got[1][2]), float(got[2][1]), str(got[2][0]), float(c.send.light.riseDeg)])
	SimCore.dispose(S)


func _t42() -> void:
	print("-- T42: the host sets the waves (rulings-2026-12-20 section 4)")
	var rows: Array = SimHorde.data().waves
	var m: int = rows.size()
	var pl: Dictionary = SimHorde.data().play
	var was: bool = bool(pl.hostWaves)
	pl.hostWaves = false
	var S: SimState = _horde(5, true, {"waves": 3})
	var offRows: bool = S.horde.count == m and DirHorde.runCount(S) == m and DirHorde.capTicksOf(S) == DirHorde.capTicks()
	for n in range(1, m + 1):
		offRows = offRows and DirHorde.waveRow(S, n) == rows[n - 1]
	var S5: SimState = _horde(5, true, {"waves": 5})
	var offHash: bool = SimHash.stateHash(S).gameplay == SimHash.stateHash(S5).gameplay
	ok(offRows and offHash, "T42 off (the control): a setup's \"waves\" is not read (%d waves, each its own row), the backstop cap.seconds (%d ticks), and 3 or 5 hash alike (%s)" % [DirHorde.runCount(S), DirHorde.capTicksOf(S), str(offHash)])
	SimCore.dispose(S5)
	SimCore.dispose(S)
	pl.hostWaves = true
	var said: Array = []
	var asked: Dictionary = {"none": -1, "3": 3, "0": 0, "40": 40, "12.0": 12.0}
	var want: Dictionary = {"none": int(pl.hostWavesDefault), "3": 3, "0": 1, "40": 12, "12.0": 12}
	var setupOk: bool = true
	for key in asked:
		var su: Dictionary = {} if int(asked[key]) < 0 else {"waves": asked[key]}
		var Q: SimState = _horde(5, true, su)
		setupOk = setupOk and Q.horde.count == int(want[key]) and DirHorde.runCount(Q) == int(want[key])
		said.append("%s: %d" % [key, Q.horde.count])
		SimCore.dispose(Q)
	S = _horde(5, true, {"waves": 3})
	S5 = _horde(5, true, {"waves": 5})
	var onHash: bool = SimHash.stateHash(S).gameplay != SimHash.stateHash(S5).gameplay
	SimCore.dispose(S5)
	ok(setupOk and onHash, "T42 on, the setup's \"waves\" (clamped 1 to 12, the default %d when none): %s; 3 and 5 hash apart (%s)" % [int(pl.hostWavesDefault), ", ".join(said), str(onHash)])
	said = []
	var good: bool = true
	for c in range(1, 13):
		S.horde.count = c
		var idx: Array = []
		var last: Dictionary = {}
		for n in range(1, c + 1):
			var r: Dictionary = DirHorde.waveRow(S, n)
			var at: int = rows.find(r) + 1
			idx.append(at if at > 0 else -n)
			last = r
		if c <= m:
			good = good and int(idx[idx.size() - 1]) == m and (c == 1 or int(idx[0]) == 1)
			for q in range(1, idx.size()):
				good = good and int(idx[q]) >= int(idx[q - 1])
		else:
			var cl: Dictionary = pl.climb
			var wantRow: Dictionary = {"fodder": maxi(0, int(rows[m - 1].fodder) + (c - m) * int(cl.fodder)), "bruiser": int(rows[m - 1].bruiser) + (c - m) * int(cl.bruiser), "speedster": int(rows[m - 1].speedster) + (c - m) * int(cl.speedster)}
			good = good and last == wantRow
		# the run ends after c waves, and not before
		S.horde.over = 0
		S.horde.wave = c - 1
		if c > 1:
			DirHorde._cleared(S)
		var early: bool = S.horde.over != 0
		S.horde.over = 0
		S.horde.wave = c
		DirHorde._cleared(S)
		var ends: bool = S.horde.over == 1
		S.horde.over = 0
		var cap: bool = DirHorde.capTicksOf(S) == int(round(float(pl.capPerWave) * float(c) / SimConst.DT))
		good = good and not early and ends and cap
		said.append("%d: rows %s%s" % [c, str(idx), "" if c <= m else " then %s" % str(last)])
	ok(good, "T42 on, each count: its rows (negative: a climbed wave), the last the last row's mix up to %d, climbing past it; the run ends after that many waves, and the backstop is %.0f s a wave: %s" % [m, float(pl.capPerWave), "; ".join(said)])
	pl.hostWaves = was
	SimCore.dispose(S)



## In this tick's events, after number z: does the body in slot k go down?
func _t43fell(fx: Array, z: int, k: int) -> bool:
	for q in range(z + 1, fx.size()):
		if fx[q].type == "cue" and str(fx[q].kind) == "horde_fall" and str(fx[q].text) == "down" and int(fx[q].actor) == k:
			return true
	return false


## Is every seat's record of pieces on body B empty?
func _t43empty(B) -> bool:
	return range(DirHorde.T_JP, DirHorde.T_JP + 4).all(func(q): return DirHorde._tg(B, q) == 0)


## A body popped by a light and left to lie in its ground window; `at` live ticks after the window opens (0 the first), seat 0 presses X, or never
## with at below 0. {"last": the ticks the window lasted (at below 0), "piece", "down" (on the press's own tick), "record" (empty, piece or other), "land",
## "whiff"}.
func _t43lie(at: int) -> Dictionary:
	var S: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
	var f = S.fighters[SimHorde.seats]
	f.y = SimFighter.floorFor(S, f, f.x, 0.0)
	S.fighters[0].y = f.y + 1.0 * BHU
	_t40press(S, SimHorde.seats, 1)
	var r: Dictionary = {"last": -1, "piece": "", "down": false, "record": "", "land": 0, "whiff": 0}
	var open: int = -1
	var pressed: bool = false
	for t in range(400):
		var k: int = _t40body(S)
		if k < 0 and not pressed:
			break
		if open < 0 and k >= 0 and DirHorde._onGround(S.fighters[k]) and DirHorde._tg(S.fighters[k], DirHorde.T_JG) != 0:
			open = t
		if open >= 0 and at >= 0 and t == open + at and k >= 0:
			var B = S.fighters[k]
			_aim(S, k)
			var i := SimIntent.new()
			i.mode = 0
			i.light = true
			S.fighters[0].hp = S.fighters[0].maxhp
			SimCore.step(S, [i, null, null, null, null])
			pressed = true
			r.piece = DirHorde.pressPiece(S, S.fighters[0])
			for z in range(S.out.fx.size()):
				if S.out.fx[z].type == "cue" and str(S.out.fx[z].kind) == "horde_blow" and str(S.out.fx[z].text) == "start":
					r.down = _t43fell(S.out.fx, z, k)
			r.record = "empty" if _t43empty(B) else ("piece" if DirHorde._tg(B, DirHorde.T_JP) == (String(r.piece).hash() & 0x7fffffff) + 1 else "other")
		else:
			S.fighters[0].hp = S.fighters[0].maxhp
			SimCore.step(S, [SimIntent.new(), null, null, null, null])
		if pressed:
			r.land += _t40cue(S.out.fx, "horde_blow").filter(func(x): return x[0] == "land").size()
			r.whiff += _t40cue(S.out.fx, "horde_blow").filter(func(x): return x[0] == "whiff").size()
			if S.fighters[0].hd.at == 0:
				break
		S.out.fx.clear()
		S.out.feed.clear()
		if open >= 0 and at < 0 and _t40body(S) < 0:
			r.last = t - open   # it went down on this tick
			break
	SimCore.dispose(S)
	return r


func _t43last() -> void:
	var n: int = int(_t43lie(-1).last)
	var a: Dictionary = _t43lie(n)
	var b: Dictionary = _t43lie(0)
	ok(n > 0 and a.piece != "" and a.down and a.record == "empty" and a.land == 0 and a.whiff == 1,
		"T43 staged, pressed on the tick its body goes down (%d ticks after the window opens): the press named %s, the body went down on that tick (%s) and its record is %s, and the blow landed %d times (0) and missed %d (1)" % [n, a.piece, str(a.down), a.record, a.land, a.whiff])
	ok(b.piece != "" and not b.down and b.record == "piece" and b.land == 1 and b.whiff == 0,
		"T43 control, pressed as the window opens: the press named %s, the record holds it (%s), and the blow landed %d times (1)" % [b.piece, b.record, b.land])


## Two seats, one standing body: `first` throws a light that breaks it; the other presses on the tick `at` of that blow (or never, at below 0).
## {"broke": the tick it broke, "piece": the other's at its press, "start": its press was taken, "off": a piece named that the body doesn't hold}.
func _t43two(first: int, at: int) -> Dictionary:
	var S: SimState = _stage([[2.0, 0.0, 1]], 1.0, true, {"juggle": true})
	var k: int = SimHorde.seats
	var r: Dictionary = {"broke": -1, "piece": "", "start": false, "off": 0}
	S.fighters[1].x = SimWrap.wrap(S.fighters[k].x + 2.0 * BHU)
	S.fighters[1].y = S.fighters[0].y
	S.fighters[1].face = -1.0
	for q in range(2):
		S.horde.mark[q] = k
		DirHorde._ts(S.fighters[q], DirHorde.T_ON, 1)
	for t in range(60):
		var ins: Array = [SimIntent.new(), SimIntent.new(), null, null, null]
		for q in range(2):
			ins[q].mode = 0
			ins[q].light = (q == first and t == 0) or (q != first and t == at)
			S.fighters[q].hp = S.fighters[q].maxhp
		SimCore.step(S, ins)
		for e in S.out.fx:
			if e.type == "cue" and str(e.kind) == "horde_break" and r.broke < 0:
				r.broke = t
			if t == at and e.type == "cue" and str(e.kind) == "horde_blow" and str(e.text) == "start" and int(e.actor) == 1 - first:
				r.start = true
				var o = S.fighters[1 - first]
				r.piece = DirHorde.pressPiece(S, o)
				var B = DirHorde._blowBody(S, o)
				if r.piece != "" and DirHorde._tg(B, DirHorde.T_JP + 2 * (1 - first)) != (String(r.piece).hash() & 0x7fffffff) + 1:
					r.off += 1
		S.out.fx.clear()
		S.out.feed.clear()
		if t > at and r.broke >= 0:
			break
	SimCore.dispose(S)
	return r


func _t43pair() -> void:
	for first in range(2):
		var m: int = int(_t43two(first, -1).broke)
		var a: Dictionary = _t43two(first, m)
		var b: Dictionary = _t43two(first, m + 1)
		ok(m > 0 and int(a.broke) == m and a.start and a.piece == "" and a.off == 0,
			"T43 staged, seat %d's blow breaks the body on tick %d and seat %d presses at it on that tick: the press is taken (%s) and names no juggle move ('%s')" % [first, m, 1 - first, str(a.start), a.piece])
		ok(b.start and b.piece != "" and b.off == 0, "T43 control, the same press one tick later names %s, and the record holds it" % b.piece)


var t43Seeds: Array = [5, 9]


func _t43() -> void:
	print("-- T43: a press that says slam is kept, and its piece is the record's")
	_t43last()
	_t43pair()
	for sd in t43Seeds:
		var su: Dictionary = PLAYS.duplicate(true)
		su.merge({"horde": true, "intro": false, "aiLevel": "medium", "juggle": true}, true)
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, su)
		var mem: Dictionary = {}
		var open: Dictionary = {}
		var said: Dictionary = {}
		var n: Dictionary = {"said": 0, "kept": 0, "spoiled": 0, "other": 0, "unsaid": 0, "pieces": 0, "pieceOff": 0, "late": 0, "lateHit": 0}
		var late: Dictionary = {}   # the seats whose blow in hand was pressed on the tick its body went down
		for t in range(3600):
			if S.horde.over != 0:
				break
			for q in range(2):
				S.fighters[q].hp = S.fighters[q].maxhp
				S.fighters[q].ki = 100.0
			SimCore.step(S, [_t41pad(S, 0, t, mem), _t41pad(S, 1, t, mem), null, null, null])
			for z in range(S.out.fx.size()):
				var e = S.out.fx[z]
				if e.type != "cue":
					continue
				var kd: String = str(e.kind)
				var a: int = int(e.actor)
				if kd == "juggle_slam":
					var M = S.fighters[a]
					var q: int = (DirHorde._tg(M, DirHorde.T_JSB) & 7) - 1   # the slamming seat
					if q >= 0 and q < 2:
						if open.has(q):
							n.kept += 1
							open.erase(q)
						elif not said.get(q, false):
							n.unsaid += 1
					continue
				if a < 0 or a > 1:
					continue
				if late.has(a) and (kd == "horde_blow" or (kd == "horde_pack" and str(e.text) == "hit")):
					n.lateHit += 1 if str(e.text) == "land" else 0
					late.erase(a)
				if kd == "horde_blow" and str(e.text) == "start":
					if open.has(a):
						n.other += 1
						open.erase(a)
					said[a] = str(e.source) == "slam"
					if said[a]:
						n.said += 1
						open[a] = true
					var B = DirHorde._blowBody(S, S.fighters[a])
					var pc: String = DirHorde.pressPiece(S, S.fighters[a])
					if pc != "":
						n.pieces += 1
						if B != null and _t43fell(S.out.fx, z, S.fighters.find(B)):
							n.late += 1   # it went down later on this tick: nothing of it is left to name a move
							n.pieceOff += 0 if _t43empty(B) else 1
							late[a] = true
						elif B == null or DirHorde._tg(B, DirHorde.T_JP + 2 * a) != (pc.hash() & 0x7fffffff) + 1:
							n.pieceOff += 1
				elif kd == "horde_pack" and str(e.text) == "hit" and open.has(a):
					n.spoiled += 1
					open.erase(a)
				elif (kd == "horde_blow" and str(e.text) == "whiff") and open.has(a):
					n.other += 1
					open.erase(a)
			S.out.fx.clear()
			S.out.feed.clear()
		ok(n.said > 20 and n.other == 0 and n.unsaid == 0 and n.kept + n.spoiled + open.size() == n.said and n.pieces > 20 and n.pieceOff == 0 and n.lateHit == 0,
			"T43 seed %d: %d presses said slam: %d slammed, %d spoiled by a pack blow, %d open at the run's end, %d otherwise (0); slams no press said, %d (0); %d pieces read at the press, %d not the record's (0); %d of them on the tick their body went down, %d of those blows landed (0)" % [sd, n.said, n.kept, n.spoiled, open.size(), n.other, n.unsaid, n.pieces, n.pieceOff, n.late, n.lateHit])
		SimCore.dispose(S)



## A staged hold by seat 0 at body k: "B" or "stick" (right), held `ticks` live ticks, then let go; steps on until the blow lands. Returns the
## events, the body's worth before and after, and the seat's ki after the release (100 at the press; full power, so three stages). spoilAt: a
## pack blow lands on the seat at that tick of the hold (-1 none).
func _t44hold(S: SimState, k: int, how: String, ticks: int, spoilAt: int = -1) -> Dictionary:
	_aim(S, k)
	S.horde.mark[0] = k
	var A = S.fighters[0]
	var M = S.fighters[k]
	A.ki = 100.0
	A.power = 100.0   # the ladder's stages are the fighter's by power (DirBeamMove.stageCount): at full power, three, so level 3 can be reached
	var w0: float = M.hd.worth
	var ev: Array = []
	var kiRel: float = -1.0
	var thrown: bool = false
	for t in range(ticks + 140):
		A.hp = A.maxhp
		M.hd.phase = 5   # it reels the whole time: it never swings, so only this seat's presses touch it
		M.hd.t = S.tick + 1000
		var i := SimIntent.new()
		i.mode = 0
		if t <= ticks:
			if how == "B":
				i.sig = t == 0
				i.sigHeld = t < ticks
			else:
				i.rsStart = t == 0
				i.rsHeld = t < ticks
				i.rsRelease = t == ticks
				i.rsDir = SimStrikeRead.RIGHT
		if t == spoilAt:
			S.horde.mark[k] = 0
			M.hd.phase = 3
			M.x = SimWrap.wrap(A.x + SimMathx.jsign(A.face) * 0.6 * DirBands.BH)   # in reach, in front
			M.y = A.y
			DirHorde._strike(S, M)
		SimCore.step(S, [i, null, null, null, null])
		ev.append_array(S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		if kiRel < 0.0 and t >= ticks:
			kiRel = A.ki
		if A.hd.at != 0:
			thrown = true
		elif thrown:
			break
	return {"ev": ev, "w0": w0, "w1": M.hd.worth, "ki": kiRel}


## B held 30 ticks by seat 0 at body k and let go, the blow stopped 2 ticks after that (pack: by a pack blow on the seat; else by its own guard press, which calls a lunge
## off), and once that's over a tap of X at the same body. released: the charge was let go; stopped: its blow was dropped; landed: it landed all the same; spent and want: the
## tap's worth and a light's; level: the charge level the tap's landing says.
func _t44spoiled(S: SimState, k: int, pack: bool) -> Dictionary:
	_aim(S, k)
	S.horde.mark[0] = k
	var A = S.fighters[0]
	var M = S.fighters[k]
	A.power = 100.0
	var r: Dictionary = {"released": false, "stopped": false, "landed": false, "level": 0, "spent": 0.0, "want": float(SimHorde.data().blow.worth.light)}
	var w: float = 0.0
	for t in range(150):
		A.hp = A.maxhp
		A.ki = 100.0
		M.hd.phase = 5
		M.hd.t = S.tick + 1000
		var i := SimIntent.new()
		i.sig = t == 0
		i.sigHeld = t < 30
		i.light = t == 90
		var was: int = A.hd.at
		if t == 32 and pack:
			S.horde.mark[k] = 0
			M.hd.phase = 3
			M.x = SimWrap.wrap(A.x + SimMathx.jsign(A.face) * 0.6 * DirBands.BH)   # in reach, in front
			M.y = A.y
			DirHorde._strike(S, M)
		elif t == 32:
			i.guard = true
			i.guardPress = true
		if t == 90:
			w = M.hd.worth
		SimCore.step(S, [i, null, null, null, null])
		if t == 32:
			r.stopped = was != 0 and A.hd.at == 0
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_charge" and String(e.text) == "release":
				r.released = true
			elif e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "land":
				if t < 90:
					r.landed = true
				else:
					r.level = int(e.stage)
		S.out.fx.clear()
		S.out.feed.clear()
	r.spent = w - M.hd.worth
	return r


## B held 30 ticks by seat 0 at body k (a bruiser that never swings), and pack blows on the seat at their ticks from the press: hits as [tick, kind], late by `late` ticks. Returns [the
## level the charged blow landed at (-1 it never did), pack blows that landed on the seat, the body lost to them, "shrug" cues, the seat went down]. brink: the seat is on its last legs.
func _t44shrug(S: SimState, k: int, hits: Array, late: int, brink: bool = false) -> Array:
	_aim(S, k)
	S.horde.mark[0] = k
	var A = S.fighters[0]
	var M = S.fighters[k]
	A.power = 100.0
	A.hp = A.maxhp
	var out: Array = [-1, 0, 0.0, 0, false]
	for t in range(110):
		A.ki = 100.0
		M.hd.kind = 2
		M.hd.phase = 5
		M.hd.t = S.tick + 1000
		var i := SimIntent.new()
		i.sig = t == 0
		i.sigHeld = t < 30
		var was: float = A.hp
		for h in hits:
			if t == int(h[0]) + late:
				S.horde.mark[k] = 0
				M.hd.kind = int(h[1])
				M.hd.phase = 3
				M.x = SimWrap.wrap(A.x + SimMathx.jsign(A.face) * 0.6 * DirBands.BH)   # in reach, in front
				M.y = A.y
				A.brink = A.brink or brink
				DirHorde._strike(S, M)
				out[4] = A.hd.phase == 7
				M.hd.kind = 2
				out[2] += was - A.hp
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if e.type != "cue":
				continue
			if String(e.kind) == "horde_pack" and String(e.text) == "hit":
				out[1] += 1
			elif String(e.kind) == "horde_charge" and String(e.text) == "shrug":
				out[3] += 1
			elif String(e.kind) == "horde_blow" and String(e.text) == "land":
				out[0] = int(e.stage)
		S.out.fx.clear()
		S.out.feed.clear()
	return out


## A staged hold as _t44hold's: [ticks from the release to the landing (-1 none), its lunge's flight in ticks (0 a step in), the level it landed at].
func _t44lands(S: SimState, k: int, how: String, ticks: int) -> Array:
	_aim(S, k)
	S.horde.mark[0] = k
	var A = S.fighters[0]
	var M = S.fighters[k]
	A.power = 100.0
	var let: int = -1
	var fly: int = 0
	for t in range(ticks + 80):
		A.hp = A.maxhp
		A.ki = 100.0
		M.hd.phase = 5
		M.hd.t = S.tick + 1000
		var i := SimIntent.new()
		if how == "B":
			i.sig = t == 0
			i.sigHeld = t < ticks
		else:
			i.rsStart = t == 0
			i.rsHeld = t < ticks
			i.rsRelease = t == ticks
			i.rsDir = SimStrikeRead.RIGHT
		SimCore.step(S, [i, null, null, null, null])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "horde_charge" and String(e.text) == "release":
				let = S.tick
				fly = A.hd.at - A.hd.t if A.hd.t > let else 0
			elif e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "land":
				return [S.tick - let, fly, int(e.stage)]
		S.out.fx.clear()
		S.out.feed.clear()
	return [-1, fly, -1]


func _t44() -> void:
	print("-- T44: charged strikes in Pile-On (rulings-2026-12-20 section 5)")
	var lv: Array = DirStick.cfg().levels
	# off (the control): B is thrown at its press
	DirHorde.setChargeForce(0)
	var S: SimState = _stage([[2.0, 0.0, 2]], 1.0, false, {})
	var k: int = SimHorde.seats
	S.fighters[k].hd.worth = 500.0
	var r: Dictionary = _t44hold(S, k, "B", 30)
	var first: int = -1
	for q in range(r.ev.size()):
		var e = r.ev[q]
		if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "start":
			first = q
			break
	ok(first >= 0 and _t40cue(r.ev, "horde_charge").is_empty() and absf(float(r.w0) - float(r.w1) - float(SimHorde.data().blow.worth.heavy)) < 0.01,
		"T44 off (the control): B is thrown at its press (no horde_charge), worth %.1f spent (blow.worth.heavy %.1f)" % [float(r.w0) - float(r.w1), float(SimHorde.data().blow.worth.heavy)])
	SimCore.dispose(S)
	DirHorde.setChargeForce(1)
	var said: Array = []
	var good: bool = DirBeamMove.strikeOn()
	for row in [["B", 1, 0, 6.0], ["B", 14, 1, 6.0], ["B", 30, 2, 9.0], ["B", 50, 3, 12.0], ["stick", 1, 0, 2.5], ["stick", 30, 2, 9.0]]:
		S = _stage([[2.0, 0.0, 2]], 1.0, false, {})
		S.fighters[k].hd.worth = 500.0
		r = _t44hold(S, k, String(row[0]), int(row[1]))
		var ch: Array = _t40cue(r.ev, "horde_charge")
		var spent: float = float(r.w0) - float(r.w1)
		var paid: float = 100.0 - float(r.ki)
		var want: int = int(row[2])
		var price: float = float(lv[want].ki) - float(lv[0].ki) if want > 0 else 0.0
		var started: bool = ch.size() > 0 and ch[0][0] == "start" and ch[0][1] == ("B" if row[0] == "B" else "stick")
		var okRow: bool = started and absf(spent - float(row[3])) < 0.01 and absf(paid - price) < 0.01
		good = good and okRow
		said.append("%s held %d: spent %.1f (want %.1f), paid %.1f ki (want %.1f)%s" % [row[0], int(row[1]), spent, float(row[3]), paid, price, "" if okRow else " <- off"])
		SimCore.dispose(S)
	ok(good, "T44 on: each hold is said (horde_charge start), thrown at its release, its worth by level and the fight's price paid then: %s" % "; ".join(said))
	# a pack blow that lands during a hold spoils it: nothing thrown, no ki
	S = _stage([[2.0, 0.0, 2]], 1.0, false, {})
	S.fighters[k].hd.worth = 500.0
	r = _t44hold(S, k, "B", 40, 20)
	var spoiled: bool = false
	var blown: bool = false
	for e in r.ev:
		if e.type == "cue" and String(e.kind) == "horde_charge" and String(e.text) == "spoiled":
			spoiled = true
		if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "start":
			blown = true
	ok(spoiled and not blown and absf(100.0 - float(r.ki)) < 0.01 and absf(float(r.w0) - float(r.w1)) < 0.01,
		"T44 a pack blow that lands at tick 20 of a 40-tick hold spoils it (horde_charge spoiled %s), nothing is thrown (%s), no ki is spent (%.1f)" % [str(spoiled), str(not blown), 100.0 - float(r.ki)])
	SimCore.dispose(S)
	# ... and one that lands in the wind-up after the release spoils the blow, its level with it: the next blow is its own
	for how in ["a pack blow", "a guard press"]:
		S = _stage([[2.0 if how == "a pack blow" else 8.0, 0.0, 2]], 1.0, false, {})
		S.fighters[k].hd.worth = 500.0
		var tap: Dictionary = _t44spoiled(S, k, how == "a pack blow")
		ok(bool(tap.released) and bool(tap.stopped) and not bool(tap.landed) and int(tap.level) == 0 and absf(float(tap.spent) - float(tap.want)) < 0.01,
			"T44 %s in a charged blow's wind-up (let go %s, stopped %s, nothing landed %s), then a tap of X: it spends %.1f (a light's %.1f) and lands as no charge (level %d, 0)" % [how, str(tap.released), str(tap.stopped), str(not tap.landed), float(tap.spent), float(tap.want), int(tap.level)])
		SimCore.dispose(S)
	# the hold is the wind-up (landsOnRelease): from the release to the landing, in reach and lunging, each level, against the switch off
	var land: int = int(DirBrawl.cfg().heavy.charge.landTicks)
	var cdat: Dictionary = SimHorde.data().charge
	var keep: bool = bool(cdat.get("landsOnRelease", false))
	var lines: Array = []
	var good3: bool = true
	for row in [["B", 1, 0, 1.0], ["B", 14, 1, 1.0], ["B", 30, 2, 1.0], ["B", 50, 3, 1.0], ["stick", 30, 2, 1.0], ["B", 1, 0, 8.0], ["B", 30, 2, 8.0], ["stick", 30, 2, 8.0]]:
		var got2: Array = []
		for v in [false, true]:
			cdat["landsOnRelease"] = v
			S = _stage([[float(row[3]), 0.0, 2]], 1.0, false, {})
			S.fighters[k].hd.worth = 500.0
			got2.append(_t44lands(S, k, String(row[0]), int(row[1])))
			SimCore.dispose(S)
		var was2: int = got2[0][0]
		var now2: int = got2[1][0]
		var fly: int = got2[1][1]   # the lunge's flight, 0 for a step in
		var fine: bool = was2 > 0 and got2[0][2] == row[2] and got2[1][2] == row[2] and (now2 == was2 if int(row[2]) == 0 else (now2 == land + fly and now2 < was2 and (fly > 0) == (float(row[3]) > 2.0)))
		good3 = good3 and fine
		lines.append("%s level %d at %.0f bh: %d ticks, %d with it%s" % [row[0], int(row[2]), float(row[3]), was2, now2, "" if fine else " <- off"])
	cdat["landsOnRelease"] = keep
	ok(good3, "T44 landsOnRelease: a charged blow from level 1 lands %d ticks after the release, a lunge's flight on top, and a tap as ever: %s" % [land, "; ".join(lines)])
	# a charge shrugs one light hit (shrugsLight): who hits, and at which ticks of a 30-tick hold (30 on: the wind-up after the release), against the switch off
	var keep2: bool = bool(cdat.get("shrugsLight", false))
	cdat["landsOnRelease"] = false   # (the longer wind-up leaves room for a hit in it)
	for row in [
			["a fodder's hit after the first flash", [[20, 1]], true], ["a speedster's", [[20, 3]], true], ["a fodder's in the wind-up", [[36, 1]], true],
			["a bruiser's hit after the first flash", [[20, 2]], false], ["a bruiser's in the wind-up", [[36, 2]], false], ["a fodder's before the first flash", [[6, 1]], false],
			["a second hit in the hold", [[16, 1], [24, 1]], false], ["a second in the wind-up", [[20, 1], [36, 1]], false], ["the second a speedster's", [[20, 1], [36, 3]], false]]:
		var tries: Array = []
		for v in [false, true]:
			cdat["shrugsLight"] = v
			var won: int = 0
			var hurt: int = 0
			var said2: int = 0
			for n2 in range(10 if v else 1):   # (off, the control: once)
				S = _stage([[1.0, 0.0, 2]], 1.0, false, {})
				S.fighters[k].hd.worth = 500.0
				var g: Array = _t44shrug(S, k, row[1], n2 % 3)
				won += int(g[0] == 2)
				hurt += int(g[1] == row[1].size() and g[2] > 0.0)
				said2 += g[3]
				SimCore.dispose(S)
			tries.append([won, hurt, said2])
		var lands: bool = row[2]
		ok(tries[0] == [0, 1, 0] and tries[1][0] == (10 if lands else 0) and tries[1][1] == 10 and tries[1][2] == (10 if lands or row[1].size() == 2 else 0),
			"T44 shrugsLight, %s: the charge lands at level 2 in %d of 10 (%d), the hits hurt in %d of 10, \"shrug\" said %d times; off, it lands in %d" % [row[0], tries[1][0], 10 if lands else 0, tries[1][1], tries[1][2], tries[0][0]])
	# ... and the count starts again with the next hold
	cdat["shrugsLight"] = true
	S = _stage([[1.0, 0.0, 2]], 1.0, false, {})
	S.fighters[k].hd.worth = 500.0
	var again: Array = [_t44shrug(S, k, [[20, 1]], 0), _t44shrug(S, k, [[20, 1]], 0)]
	ok(again[0][0] == 2 and again[1][0] == 2, "T44 shrugsLight: each charge shrugs off its own one (two holds, a hit in each: levels %d and %d, 2 and 2)" % [again[0][0], again[1][0]])
	SimCore.dispose(S)
	# ... and the hit that puts the player down does so; inside the down's grace it's an ordinary hit, so it is shrugged off
	for grace in [0, 1]:
		DirHorde.setGraceForce(grace)
		var fell: Array = []
		for at in [20, 36]:
			S = _stage([[1.0, 0.0, 2]], 1.0, false, {})
			S.fighters[k].hd.worth = 500.0
			var dn: Array = _t44shrug(S, k, [[at, 1]], 0, true)
			fell.append([dn[0], dn[3], dn[4]])
			SimCore.dispose(S)
		var must: Array = [-1, 0, true] if grace == 0 else [2, 1, false]
		ok(fell == [must, must], "T44 shrugsLight, a fodder's hit on a player at the brink, in the hold and in the wind-up, the down's grace %s: [level landed, shrugs said, down] %s (%s each)" % ["on" if grace == 1 else "off", str(fell), str(must)])
	DirHorde.setGraceForce(-1)
	cdat["shrugsLight"] = keep2
	cdat["landsOnRelease"] = keep
	# a heavy break launches at plannerShare by level (juggle on)
	var ps: Dictionary = SimHorde.data().juggle.plannerShare
	var shares: Array = []
	var good2: bool = true
	for lvl in [-1, 1, 2, 3]:
		S = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
		var A = S.fighters[0]
		var M = S.fighters[k]
		var base: float = SimPower.sendForce(S, A, 1800.0, "koFallback")
		DirHorde._break(S, A, M, 3, 0, lvl)
		var got: float = DirHorde.sendForceForTests / base
		var want2: float = float(ps.get("level%d" % lvl, 0.0)) if lvl >= 1 else float(ps.heavy)
		good2 = good2 and absf(got - want2) < 0.001
		shares.append("%s %.2f (%.2f)" % ["tap" if lvl < 1 else "level %d" % lvl, got, want2])
		SimCore.dispose(S)
	ok(good2, "T44 a heavy break's launch at plannerShare: %s" % ", ".join(shares))
	# seeded two-seat runs with the charge and the juggle on: every hold is released or spoiled. Seeds from 5 until more than 10 holds have
	# started (the count a seed gives moves with every change to the pack's play; the rule is about each hold, so the sample is what's fixed)
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "aiLevel": "medium", "juggle": true}, true)
	var n: Dictionary = {"start": 0, "release": 0, "spoiled": 0, "slam": 0}
	var open: int = 0
	var seeds: Array = []
	for sd in [5, 6, 7, 8]:
		if int(n.start) > 10:
			break
		seeds.append(sd)
		var mem: Dictionary = {}
		S = SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, su)
		for t in range(2400):
			if S.horde.over != 0:
				break
			for q in range(2):
				S.fighters[q].hp = S.fighters[q].maxhp
				S.fighters[q].ki = 100.0
			var ins: Array = [_t41pad(S, 0, t, mem), _t41pad(S, 1, t, mem), null, null, null]
			for q in range(2):
				var i: SimIntent = ins[q]
				i.sigHeld = i.sig or (t % 40 < 25 and DirHorde._tg(S.fighters[q], DirHorde.T_CK) == 2)   # B held a while now and then
			SimCore.step(S, ins)
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_charge" and n.has(String(e.text)):
					n[String(e.text)] = int(n[String(e.text)]) + 1
				elif e.type == "cue" and String(e.kind) == "horde_slam":
					n.slam = int(n.slam) + 1
			S.out.fx.clear()
			S.out.feed.clear()
		for q in range(2):
			if DirHorde._tg(S.fighters[q], DirHorde.T_CH) != 0:
				open += 1
		SimCore.dispose(S)
	ok(int(n.start) > 10 and int(n.start) == int(n.release) + int(n.spoiled) + open,
		"T44 two-seat runs (seeds %s, 40 s each, charge and juggle on): %s; open at the ends %d; every hold released or spoiled" % [str(seeds), str(n), open])
	DirHorde.setChargeForce(-1)



func _t45() -> void:
	print("-- T45: the juggle's ceiling (rulings-2026-12-20 section 2)")
	var c: Dictionary = SimHorde.data().juggle
	var cb: float = float(c.ceilingBh) * DirBands.BH
	var S: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
	var A = S.fighters[0]
	var M = S.fighters[SimHorde.seats]
	M.y = SimFighter.floorFor(S, M, M.x, M.z) + 12.0 * DirBands.BH
	DirHorde._break(S, A, M, 1, 0)
	var base: float = float(DirHorde._tg(M, DirHorde.T_JY))
	var got: Array = []
	for row in [[0.0, 0], [1.5, 0], [1.5, SimStrikeRead.UP + 1]]:
		M.y = base + float(row[0]) * DirBands.BH
		var n: int = DirHorde._tg(M, DirHorde.T_JH)
		DirHorde._jugHit(S, A, M, 1, int(row[1]))
		var t: Dictionary = c.send.light
		var want: float = DirHorde._sendSpeed(float(t.bh) * pow(float(c.rehitMul), float(n)), float(t.riseDeg))
		got.append([M.jug.vy, SimDetMath.hypot(M.jug.vx, M.jug.vy), want])
	var under: bool = float(got[0][0]) > 0.0
	var level: bool = absf(float(got[1][0])) < 1e-6 and absf(float(got[1][1]) - float(got[1][2])) < 0.5
	var upLevel: bool = absf(float(got[2][0])) < 1e-6 and absf(float(got[2][1]) - float(got[2][2])) < 0.5
	ok(under and level and upLevel,
		"T45 staged (ceiling %.0f units over its base): under it a plain catch rises (vy %.1f); 1.5 bh over it a plain catch goes level (vy %.1f) at its speed (%.1f of %.1f), and an up strike too (vy %.1f, %.1f of %.1f)" % [cb, float(got[0][0]), float(got[1][0]), float(got[1][1]), float(got[1][2]), float(got[2][0]), float(got[2][1]), float(got[2][2])])
	SimCore.dispose(S)
	for sd in [5, 9]:
		var su: Dictionary = PLAYS.duplicate(true)
		su.merge({"horde": true, "intro": false, "aiLevel": "medium", "juggle": true}, true)
		S = SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, su)
		var mem: Dictionary = {}
		var n2: Dictionary = {"sends": 0, "over": 0, "overRising": 0}
		var top: float = 0.0
		for t in range(3600):
			if S.horde.over != 0:
				break
			for q in range(2):
				S.fighters[q].hp = S.fighters[q].maxhp
				S.fighters[q].ki = 100.0
			SimCore.step(S, [_t41pad(S, 0, t, mem), _t41pad(S, 1, t, mem), null, null, null])
			for e in S.out.fx:
				if e.type == "cue" and String(e.kind) == "horde_juggle":
					var B = S.fighters[int(e.actor)]
					n2.sends += 1
					if B.y >= float(DirHorde._tg(B, DirHorde.T_JY)) + cb:   # (the game's own line, DirHorde._overCeiling: at or over it, exactly)
						n2.over += 1
						if B.jug != null and float(B.jug.vy) > 1e-6:
							n2.overRising += 1
			for k in range(SimHorde.seats, S.fighters.size()):
				var f = S.fighters[k]
				if DirHorde.broken(f) and f.jug != null:
					top = maxf(top, (f.y - float(DirHorde._tg(f, DirHorde.T_JY))) / DirBands.BH)
			S.out.fx.clear()
			S.out.feed.clear()
		ok(int(n2.sends) > 20 and int(n2.overRising) == 0,
			"T45 seed %d (QA's read): %d catches, %d made at or over the ceiling, of which rising %d (0); the highest a juggled body rose over its base, %.2f bh" % [sd, int(n2.sends), int(n2.over), int(n2.overRising), top])
		SimCore.dispose(S)



func _t46beamIn(S: SimState, ticks: int) -> Array:
	var ev: Array = []
	for t in range(ticks):
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			if not f.out and f.hd.phase >= 1 and f.hd.phase <= 5:
				f.hd.phase = 5   # it reels the whole time: it never swings or moves off the line
				f.hd.t = S.tick + 1000
		SimCore.step(S, [SimIntent.new(), SimIntent.new(), null, null, null])
		ev.append_array(S.out.fx)
		S.out.fx.clear()
		S.out.feed.clear()
		if S.beams.is_empty() and t > 2:
			break
	return ev


func _t46() -> void:
	print("-- T46: beams in Pile-On (rulings-2026-12-20 section 5)")
	DirHorde.setPushForce(0)   # (these rows are the beam before beams.push, whose own check is beam_push_check.gd)
	var forced: bool = false
	DirBeamSpace.setForce(1)
	if not DirBeamSpace.on():
		DirBeamMove.setForce(1)
		DirBeamAim.setForce(1)
		forced = true
	if not DirBeamSpace.on():
		ok(false, "T46: the beam in space can't be turned on here (DirBeamMove %s, DirBeamAim %s)" % [str(DirBeamMove.on()), str(DirBeamAim.on())])
		DirHorde.setPushForce(-1)
		DirBeamSpace.setForce(-1)
		return
	var k: int = SimHorde.seats
	# (a) off: refused
	DirHorde.setBeamsForce(0)
	var S: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {})
	var i := SimIntent.new()
	i.mode = 0
	i.rsStart = true
	i.rsHeld = true
	i.rsMask = DirStick.RB
	i.stanceMask |= DirStick.RB
	i.rsDir = SimStrikeRead.RIGHT
	SimCore.step(S, [i, null, null, null, null])
	var refused: bool = false
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "stick_refused" and String(e.source) == "horde_sig":
			refused = true
	ok(refused, "T46 off (the control): the stick's beam in Pile-On is refused (stick_refused horde_sig)")
	SimCore.dispose(S)
	DirHorde.setBeamsForce(1)
	# (b) a row of bodies and the partner in the line: each body is touched once, 2 x the stage; the partner never
	S = _stage([[2.0, 0.0, 1], [3.2, 0.0, 2], [4.4, 0.0, 1]], 1.0, true, {})
	var A = S.fighters[0]
	var P = S.fighters[1]
	var face: float = SimMathx.jsign(A.face)
	P.x = SimWrap.wrap(A.x + face * 5.6 * DirBands.BH)   # the partner in the line, past the three
	P.y = A.y
	P.vx = 0.0
	P.vy = 0.0
	var w0: Array = []
	for q in range(3):
		var f = S.fighters[k + q]
		f.x = SimWrap.wrap(A.x + face * [2.0, 3.2, 4.4][q] * DirBands.BH)
		f.y = A.y
		f.hd.worth = 100.0
		w0.append(f.hd.worth)
	var hp0: float = P.hp
	S.horde.mark[0] = k + 1
	A.ki = 100.0
	DirBeamSpace.fire(S, A, 2)
	var bm = S.beams[S.beams.size() - 1]
	var geo: Array = ["the stream %s, %.0f units a tick, half-width %.0f + %.0f" % [str(bm.segOn), bm.sv, bm.hw, float(DirBeamSpace.cfg().bodyR)]]
	for q in range(3):
		var f = S.fighters[k + q]
		var gx: float = SimWrap.sdx(bm.ox, f.x)
		var gy: float = (f.y + DirBeamSpace.CHEST) - bm.oy
		geo.append("body %d: along %.1f, off %.1f, phase %d" % [q, gx * bm.ux + gy * bm.uy, absf(gx * bm.uy - gy * bm.ux), f.hd.phase])
	var ev: Array = _t46beamIn(S, 160)
	var spent: Array = []
	var good: bool = true
	for q in range(3):
		var d: float = float(w0[q]) - S.fighters[k + q].hd.worth
		spent.append(d)
		good = good and absf(d - 2.0 * float(SimHorde.data().beams.worthPerStage)) < 0.01
	var touches: int = 0
	for e in ev:
		if e.type == "cue" and String(e.kind) == "beam_touch":
			touches += 1
	ok(good and absf(P.hp - hp0) < 0.001 and touches == 3, "T46 on: a stage-2 beam down a row of three, the partner standing in it: the bodies spent %s (4 each), %d touches (3), the partner's health %.1f of %.1f (untouched); %s" % [str(spent), touches, P.hp, hp0, "; ".join(geo)])
	SimCore.dispose(S)
	# (c) a body it breaks is sent along its line (the juggle on)
	S = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
	A = S.fighters[0]
	var M = S.fighters[k]
	M.hd.worth = 1.0
	A.ki = 100.0
	DirBeamSpace.fire(S, A, 1)
	var bx: float = S.beams[S.beams.size() - 1].ux
	var by: float = S.beams[S.beams.size() - 1].uy
	var t: int = 0
	while not DirHorde.broken(M) and t < 60:
		_t46beamIn(S, 1)
		t += 1
	var dot: float = -2.0
	if DirHorde.broken(M) and M.jug != null:
		var vl: float = SimDetMath.hypot(M.jug.vx, M.jug.vy)
		dot = (M.jug.vx * bx + M.jug.vy * by) / maxf(vl, 1e-6)
	ok(DirHorde.broken(M) and dot > 0.999, "T46 a body the beam breaks is broken (%s) and sent along the beam's line (its send against the line: %.4f, 1 along it)" % [str(DirHorde.broken(M)), dot])
	SimCore.dispose(S)
	# (d) a pack blow spoils a beam's charge: no ki
	S = _stage([[2.0, 0.0, 2]], 1.0, false, {})
	A = S.fighters[0]
	M = S.fighters[k]
	A.ki = 100.0
	DirStick._s(A, DirStick.ST_ON, 3)
	A.beamCharge = S.T
	S.horde.mark[k] = 0
	M.hd.phase = 3
	M.x = SimWrap.wrap(A.x + SimMathx.jsign(A.face) * 0.6 * DirBands.BH)
	M.y = A.y
	DirHorde._strike(S, M)
	var taken: bool = false
	for e in S.out.fx:
		if e.type == "cue" and String(e.kind) == "stick_refused" and String(e.text) == "beam" and String(e.source) == "taken":
			taken = true
	S.out.fx.clear()
	ok(taken and DirStick._g(A, DirStick.ST_ON) == 0 and absf(A.ki - 100.0) < 0.001, "T46 a pack blow that lands spoils a beam's charge (stick_refused beam taken %s), and no ki is spent (%.1f)" % [str(taken), A.ki])
	SimCore.dispose(S)
	# (e) RB and the stick, held and let go, fire one in Pile-On
	S = _stage([[3.0, 0.0, 2]], 1.0, false, {})
	A = S.fighters[0]
	M = S.fighters[k]
	S.horde.mark[0] = k
	var hold: int = int((DirBeamMove.cfg().stageTicks as Array)[0]) + 4
	var fired: bool = false
	for tt in range(hold + 120):
		A.ki = 100.0
		A.hp = A.maxhp
		M.hd.phase = 5
		M.hd.t = S.tick + 1000
		var j := SimIntent.new()
		j.mode = 0
		if tt <= hold:
			j.rsStart = tt == 0
			j.rsHeld = tt < hold
			j.rsRelease = tt == hold
			j.rsMask = DirStick.RB
			j.stanceMask |= DirStick.RB
			j.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(A.x, M.x) >= 0.0 else SimStrikeRead.LEFT
			j.rsAim = DirBeamSpace.sectorTo(S, A, M)
		SimCore.step(S, [j, null, null, null, null])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "beam_fire" and int(e.actor) == 0:
				fired = true
		S.out.fx.clear()
		S.out.feed.clear()
		if fired:
			break
	ok(fired, "T46 RB with the stick, held %d ticks and let go, fires a beam in Pile-On (beam_fire)" % hold)
	SimCore.dispose(S)
	DirHorde.setPushForce(-1)
	DirHorde.setBeamsForce(-1)
	DirBeamSpace.setForce(-1)
	if forced:
		DirBeamMove.setForce(-1)
		DirBeamAim.setForce(-1)



func _t47m(i: SimIntent, man: bool) -> SimIntent:
	i.targetManual = man
	return i


func _t47() -> void:
	print("-- T47: auto-target off (rulings-2026-12-19 section 8.4)")
	_tOn(true)
	# a fall: the target at 1 bh falls, a body 5 bh in front: on, the fall's pick (p3); off, nobody, said
	var got: Array = []
	for man in [false, true]:
		var S := _stage([[1.0, 0.0, 1], [5.0, 0.0, 1], [-2.0, 0.0, 1]], 1.0)
		_aim(S, 2)
		S.fighters[0].input.targetManual = man
		DirHorde.fell(S, 2, 1)
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		ev.append_array(_press(S, _t47m(SimIntent.new(), man)))
		var cs: Array = _cues(ev, "horde_target")
		got.append([int(S.horde.mark[0]) if DirHorde.hasTarget(S.fighters[0]) else -1, cs])
		SimCore.dispose(S)
	ok(got[0][0] == 3 and got[1][0] == -1 and got[1][1].size() == 1 and got[1][1][0][0] == "fall" and String(got[1][1][0][1]).split("|")[0] == "",
		"T47 a fall: auto-target on (the control) hands it to p%d; off, nobody, said once (%s)" % [got[0][0], str(got[1][1])])
	# a press with no target, a body 1 bh in front: on, the press takes it; off, a swing at the air (and no target)
	var r: Array = []
	for man in [false, true]:
		var S := _stage([[1.0, 0.0, 1]], 1.0)
		_aim(S, -1, 2)
		S.fighters[0].input.targetManual = man
		r.append([_went(S, _press(S, _t47m(_x(), man))), DirHorde.hasTarget(S.fighters[0])])
		SimCore.dispose(S)
	ok(r[0][0] == "p2" and r[0][1] and r[1][0] == "air" and not r[1][1], "T47 a press with no target, a body 1 bh in front: on (the control) %s, taken %s; off %s, taken %s" % [r[0][0], str(r[0][1]), r[1][0], str(r[1][1])])
	# pointing still picks: a right-stick flick left, bodies 3 bh either side
	var rs := SimIntent.new()
	rs.rsStart = true
	rs.rsHeld = true
	rs.rsDir = SimStrikeRead.LEFT
	rs.targetManual = true
	var S2 := _stage([[-3.0, 0.0, 1], [3.0, 0.0, 1]], 1.0)
	_aim(S2, -1, 3)
	S2.fighters[0].input.targetManual = true
	var pw: String = _went(S2, _press(S2, rs))
	SimCore.dispose(S2)
	# a kept target in reach is still hit
	S2 = _stage([[0.9, 0.0, 2], [-0.7, 0.0, 1]], 1.0)
	_aim(S2, 2)
	S2.fighters[0].input.targetManual = true
	var kw: String = _went(S2, _press(S2, _t47m(_x(), true)))
	SimCore.dispose(S2)
	ok(pw == "p2" and kw == "p2", "T47 off, the player's own picks stand: a flick left takes the body on the left (%s); a kept target in reach is hit (%s)" % [pw, kw])
	# past the reach: the target 20 bh off (inside the leash), an enemy 1 bh in front: on, the enemy on you comes first; off, a swing at the air,
	# the target kept
	r = []
	var reachBh: float = 0.0
	for man in [false, true]:
		var S := _stage([[20.0, 0.0, 1], [1.0, 0.0, 1]], 1.0)
		reachBh = DirHorde.lungeReach(S) / DirBands.BH
		_aim(S, 2)
		S.fighters[0].input.targetManual = man
		r.append([_went(S, _press(S, _t47m(_x(), man))), int(S.horde.mark[0]) if DirHorde.hasTarget(S.fighters[0]) else -1])
		SimCore.dispose(S)
	ok(r[0][0] == "p3" and r[1][0] == "air" and r[1][1] == 2, "T47 past the reach (%.1f bh), an enemy on you: on (the control) %s; off %s, the target kept (p%d)" % [reachBh, r[0][0], r[1][0], r[1][1]])
	# a kept press whose body fell: a body 1.2 bh behind; on, it steps to it; off, dropped, said, no step
	var res: Array = []
	for man in [false, true]:
		var S := _stage([[0.8, 0.0, 1], [-1.2, 0.0, 1]], 1.0)
		_aim(S, 2)
		S.fighters[0].input.targetManual = man
		var starts: Array = []
		var kept: int = 0
		for t in range(60):
			var i := SimIntent.new()
			i.light = t == 0 or t == 2
			i.targetManual = man
			for cc in _cues(_press(S, i), "horde_blow"):
				if cc[0] == "start":
					starts.append(int(S.horde.mark[0]))
				elif cc[0] == "air" and cc[1] == "kept":
					kept += 1
		res.append([starts, kept, DirHorde.hasTarget(S.fighters[0])])
		SimCore.dispose(S)
	ok(res[0][0] == [2, 3] and res[1][0] == [2] and res[1][1] == 1 and not res[1][2],
		"T47 a kept press whose body fell: on (the control) it steps (starts %s); off, dropped, said (starts %s, dropped %d), and nobody (%s)" % [str(res[0][0]), str(res[1][0]), res[1][1], str(not res[1][2])])
	_tOn(false)


## T48 (Camera's partner inset, cues only): horde_break says who broke the body (attacker, the seat) and what with (cause: blow, beam,
## signature or shot; stage: a blow's charge level, a beam's stage), and a seat's landed blow says so (horde_blow "land": actor the seat,
## stage its charge level, weight its weight, cause "guard" when a bruiser's guard took it).
func _t48() -> void:
	print("-- T48: the partner inset's cues (Camera, rulings-2026-12-20 section 8)")
	var got: Array = []
	var good: bool = true
	for row in [[-1, 1, "blow", 0], [1, 3, "blow", 1], [3, 3, "blow", 3], [-1, 2, "beam", 4], [-1, 2, "signature", 6], [-1, 2, "shot", 2]]:
		var S: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true})
		var A = S.fighters[0]
		var M = S.fighters[SimHorde.seats]
		S.out.fx.clear()
		if String(row[2]) == "blow":
			DirHorde._break(S, A, M, int(row[1]), 0, int(row[0]))
		else:
			DirHorde._break(S, A, M, int(row[1]), 0, -1, PackedFloat64Array([1.0, 0.0]), String(row[2]), int(row[3]))
		var e = null
		for x in S.out.fx:
			if x.type == "cue" and String(x.kind) == "horde_break":
				e = x
		var want: int = int(row[3])
		var ok1: bool = e != null and int(e.attacker) == 0 and String(e.cause) == String(row[2]) and int(e.stage) == want
		good = good and ok1
		got.append("%s %s" % [String(e.cause) if e != null else "none", str(int(e.stage)) if e != null else "-"])
		SimCore.dispose(S)
	ok(good, "T48 horde_break says who and what broke the body: attacker the seat, cause and stage (%s)" % ", ".join(got))
	# a charged blow that lands says its level (T44's holds: B held 14 ticks is level 1, 50 level 3; the stick held 30 level 2, at full power)
	DirHorde.setChargeForce(1)
	DirBeamMove.setStrikeForce(1)
	var lands: Array = []
	var good2: bool = true
	for row in [["B", 1, 0], ["B", 14, 1], ["B", 50, 3], ["stick", 30, 2]]:
		var S3: SimState = _stage([[2.0, 0.0, 2]], 1.0, false, {})
		var k3: int = SimHorde.seats
		S3.fighters[k3].hd.worth = 500.0
		var r3: Dictionary = _t44hold(S3, k3, String(row[0]), int(row[1]))
		var le = null
		for e in r3.ev:
			if e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "land":
				le = e
				break
		var ok3: bool = le != null and int(le.actor) == 0 and int(le.attacker) == 0 and int(le.stage) == int(row[2]) and String(le.source) == String(S3.fighters[k3].keys)
		good2 = good2 and ok3
		lands.append("%s held %d: %s" % [row[0], int(row[1]), ("level %d, %s" % [int(le.stage), String(le.weight)]) if le != null else "no land cue"])
		SimCore.dispose(S3)
	ok(good2, "T48 a seat's landed blow says its seat, its body and its charge level (horde_blow land): %s" % "; ".join(lands))
	# a seeded two-seat run, the charge and the juggle on: every landed blow and every break says so, in range
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"horde": true, "intro": false, "aiLevel": "medium", "juggle": true}, true)
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 5, {"p1": false, "p2": false}, su)
	var mem: Dictionary = {}
	var n := {"land": 0, "charged": 0, "guarded": 0, "badLand": 0, "break": 0, "badBreak": 0, "damage": 0}
	var causes: Dictionary = {}
	var rel: Dictionary = {}   # the releases by level (horde_charge "release", source the level)
	for t in range(1800):
		if S2.horde.over != 0:
			break
		for q in range(2):
			S2.fighters[q].hp = S2.fighters[q].maxhp
			S2.fighters[q].ki = 100.0
			S2.fighters[q].power = 100.0   # (full power: three stages, so a hold can reach level 3, as _t44hold has it)
		var ins: Array = [_t41pad(S2, 0, t, mem), _t41pad(S2, 1, t, mem), null, null, null]
		for q in range(2):
			var i: SimIntent = ins[q]
			i.sigHeld = i.sig or (t % 40 < 25 and DirHorde._tg(S2.fighters[q], DirHorde.T_CK) == 2)   # B held a while now and then
		SimCore.step(S2, ins)
		for e in S2.out.fx:
			if e.type == "damage" and int(e.attacker) >= 0 and int(e.attacker) < SimHorde.seats and int(e.victim) >= SimHorde.seats:
				n.damage += 1
			if e.type != "cue":
				continue
			if String(e.kind) == "horde_charge" and String(e.text) == "release":
				rel[String(e.source)] = int(rel.get(String(e.source), 0)) + 1
			if String(e.kind) == "horde_blow" and String(e.text) == "land":
				n.land += 1
				n.charged += 1 if int(e.stage) >= 1 else 0
				n.guarded += 1 if String(e.cause) == "guard" else 0
				if int(e.actor) < 0 or int(e.actor) >= SimHorde.seats or int(e.attacker) != int(e.actor) or int(e.stage) < 0 or int(e.stage) > 3 or not ["light", "medium", "heavy"].has(String(e.weight)) or not ["", "guard"].has(String(e.cause)):
					n.badLand += 1
			elif String(e.kind) == "horde_break":
				n["break"] += 1
				causes[String(e.cause)] = int(causes.get(String(e.cause), 0)) + 1
				if int(e.attacker) < 0 or int(e.attacker) >= SimHorde.seats or not ["blow", "beam", "signature", "shot", "body", "landing"].has(String(e.cause)) or int(e.stage) < 0 or int(e.stage) > 6:
					n.badBreak += 1
		S2.out.fx.clear()
		S2.out.feed.clear()
	SimCore.dispose(S2)
	DirHorde.setChargeForce(-1)
	DirBeamMove.setStrikeForce(-1)
	ok(int(n.land) > 0 and int(n.badLand) == 0 and int(n.land) <= int(n.damage), "T48 a two-seat run (seed 5, 30 s, full power, charge and juggle on): %d landed blows said (%d charged, %d guarded; %d seat hits on bodies), %d out of range; releases by level %s" % [n.land, n.charged, n.guarded, n.damage, n.badLand, str(rel)])
	ok(int(n["break"]) > 0 and int(n.badBreak) == 0, "T48 the same run: %d breaks, every one with its seat and a cause (%s), %d out of range" % [n["break"], str(causes), n.badBreak])


## T49 (the projectile meeting, docs/architecture/projectile-meet.md): a juggled body keeps who sent it, so a building it meets reads that
## seat's tier (SimJuggle.send's o.by, Simulation's grant). The meeting on: a seat's break sends it with its keys kept; the meeting off: as
## before, nobody (the juggle's byKeys is a slam's alone).
func _t49() -> void:
	print("-- T49: a juggled body keeps its sender (the projectile meeting)")
	var got: Array = []
	for meet in [true, false]:
		var S: SimState = _stage([[2.0, 0.0, 1]], 1.0, false, {"juggle": true, "meet": meet})
		var A = S.fighters[0]
		var M = S.fighters[SimHorde.seats]
		DirHorde._break(S, A, M, 1, 0)
		var keys: String = String(M.jug.byKeys) if M.jug != null else "(no juggle)"
		got.append([meet, S.meetOn, keys, String(A.keys)])
		SimCore.dispose(S)
	ok(bool(got[0][1]) and String(got[0][2]) == String(got[0][3]) and String(got[0][2]) != "" and not bool(got[1][1]) and String(got[1][2]) == "",
		"T49 the meeting on, a break's send keeps its seat as the sender (%s, the seat %s); off, nobody (\"%s\")" % [String(got[0][2]), String(got[0][3]), String(got[1][2])])
