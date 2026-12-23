extends SceneTree
## Horde, first size: the build's own rows beyond Encounter's trial check (sim/director/tools/horde_check.gd), on Game Design's page
## (docs/design/horde-first-size.md). Simulation.
##   godot --headless --path . --script res://sim/core/tools/horde_build_check.gd [-- --negative-control]
## Rows: a bolt that lands on a fodder fells it and a charged shot counts 2.5 (page section 1); energy for a knock-out, its key flipped on
## (question 6); the body's read said once each way down (horde_worn half and quarter, horde_last); a transformation plays live in a horde
## match (no frozen tick: page section 6); a horde match with the intro asked for starts flat (no entrance for an away seat); a place's power
## is 0 at every tick's end; the switch off makes no horde state; with World's roof send on, the seats start by its town in match setup; a ground
## picked by hand ("startPicked") beats that town: both seats and the first wave stay on it, a fall's send finds no roof there, and it replays.
## --negative-control: the blast row run with blow.shot's worths at 0 must fail (a blast that counts nothing fells nothing).

const PLAYS: Dictionary = {"horde": true, "planet": 7, "touch": 2, "planetGen": 3, "v2": [true, true], "assists": [[], []]}
## World's rift start on planet 7 (WorldStarts' job, 2026-12-22), some 18,000 units from the planet's town: a picked ground for the row.
const RIFT: Dictionary = {"cols": 4800, "c": ["bfeee2e0b88db438", "3fd0b30c782b98fb", "bf922c52ff9c1ed5"], "t": ["bfd0bc09f85cd78b", "bfeeda541a800000", "3fa722a8c71a7f95"]}

var fails: int = 0
var checks: int = 0
var neg: bool = false


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


func _match(seed: int, more: Dictionary = {}) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge(more, true)
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, su)
	return S


func _step(S: SimState, i0 = null) -> Array:
	SimCore.step(S, [i0, null, null, null, null])
	var ev: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	S.out.feed.clear()
	return ev


## A shot of this kind lands on M from A, as SimShots.hitFighter makes it land: its damage, then its event (a stand-in shot record).
func _shot(S: SimState, A, M, kind: String) -> void:
	var sh := SimState.Shot.new()
	sh.owner = S.fighters.find(A)
	sh.kind = kind
	sh.dmg = 10.0
	sh.x = M.x
	sh.y = M.y
	SimDamage.hurt(S, M, sh.dmg, A, "spread", "blast", "", true)
	SimFx.shotHit(S, sh, M, "hit")


## The first pack body in the fight (arrived, not sent), or null.
func _inFight(S: SimState):
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if not f.out and f.hd.phase >= 2 and f.hd.phase <= 5:
			return f
	return null


## Blasts on the pack: the seat stands still and the pack comes to it; a damage event of kind blast is put on a pack body in the fight by the
## ordinary hit, as a shot's landing makes one (DirBlast's hit), and DirHorde.shots reads it at the step's end.
func _blastRow() -> void:
	var S := _match(21)
	var M = null
	for t in range(1200):
		_step(S)
		M = _inFight(S)
		if M != null and M.hd.kind == 1:
			break
	ok(M != null and M.hd.kind == 1, "a fodder is in the fight")
	if M == null:
		return
	var A = S.fighters[0]
	var f0: int = S.horde.felled
	var k: int = S.fighters.find(M)
	M.hd.worth = 1.0   # a fodder at the first size's toughness (page section 1): the row reads what a bolt counts, not pack.fodder.worth (Encounter's tuning, docs/design/pile-on-tuning.md target 1)
	_shot(S, A, M, "bolt")   # a bolt's landing
	DirHorde.shots(S)
	S.out.fx.clear()
	var felled: bool = S.horde.felled == f0 + 1 and (S.fighters[k].out or S.fighters[k].hd.phase == 6)
	if neg:
		ok(not felled, "NEGATIVE CONTROL: a blast that counts nothing fells nothing")
		return
	ok(felled, "page section 1: a bolt that lands on a fodder fells it (felled %d -> %d)" % [f0, S.horde.felled])
	# a charged shot on a grunt (4 toughness: 2.5 a shot, so two fell it). Wave 1 is all fodder, so the next body in the fight is made a bruiser
	var G = null
	for t in range(1200):
		_step(S)
		G = _inFight(S)
		if G != null:
			break
	if G == null:
		ok(false, "a body came into the fight")
		return
	G.hd.kind = 2
	G.hd.worth = 4.0   # a grunt at the first size's toughness (page section 1): the row reads what a charged shot counts, not pack.<kind>.worth
	var w0: float = G.hd.worth
	_shot(S, A, G, "charged")
	DirHorde.shots(S)
	S.out.fx.clear()
	ok(absf(G.hd.worth - (w0 - 2.5)) < 1e-9 and not G.out and G.hd.phase == 5, "a charged shot counts 2.5 (%.1f -> %.1f) and the grunt reels" % [w0, G.hd.worth])
	var f1: int = S.horde.felled
	_shot(S, A, G, "charged")
	DirHorde.shots(S)
	S.out.fx.clear()
	ok(S.horde.felled == f1 + 1 and G.hd.phase == 6, "a second charged shot fells it, sent 1 bh (phase %d)" % G.hd.phase)


## Energy for a knock-out (question 6), its key flipped on: the seat that fells a fodder gains energyOnFall.fodder.
func _energyRow() -> void:
	var d: Dictionary = SimHorde.data()
	var was: bool = bool(d.energyOnFall.enabled)
	d.energyOnFall.enabled = true
	var S := _match(22)
	var M = null
	for t in range(1200):
		_step(S)
		M = _inFight(S)
		if M != null and M.hd.kind == 1:
			break
	var A = S.fighters[0]
	A.ki = 50.0
	DirHorde._fell(S, A, M, 1)
	ok(absf(A.ki - (50.0 + float(d.energyOnFall.fodder))) < 1e-9, "question 6's key on: a fodder's fall gives its feller %.0f energy (%.1f)" % [float(d.energyOnFall.fodder), A.ki])
	d.energyOnFall.enabled = was
	var S2 := _match(22)
	for t in range(1200):
		_step(S2)
		M = _inFight(S2)
		if M != null and M.hd.kind == 1:
			break
	S2.fighters[0].ki = 50.0
	DirHorde._fell(S2, S2.fighters[0], M, 1)
	ok(S2.fighters[0].ki == 50.0, "the key off (as shipped): a fall gives nothing")


## The body's read: half, quarter, last legs, each said once on the way down.
func _wornRow() -> void:
	var S := _match(23)
	var A = S.fighters[0]
	var said: Array = []
	for st in [0.49, 0.48, 0.24, 0.0, 0.0]:
		A.hp = A.maxhp * st
		for e in _step(S):
			if e.type == "cue" and (String(e.kind) == "horde_worn" or String(e.kind) == "horde_last") and int(e.actor) == 0:
				said.append(String(e.kind) + ":" + String(e.text))
	ok(said == ["horde_worn:half", "horde_worn:quarter", "horde_last:"], "the body's read: half, a quarter, the last legs, each once (%s)" % str(said))


## A transformation in a horde match plays live: no frozen tick (the pause bank's request answers live).
func _pauseRow() -> void:
	var S := _match(24)
	for t in range(30):
		_step(S)
	var r: Dictionary = SimPause.request(S, SimPause.TRANSFORM, 0)
	ok(String(SimPause.VERSIONS[int(r.version)]) == "live" and S.pause.left == 0, "page section 6: a transformation plays live in a horde match (%s, %d frozen ticks)" % [String(SimPause.VERSIONS[int(r.version)]), S.pause.left])


## The intro asked for: a horde match starts flat; the away seat is parked, with no entrance and no crater.
func _introRow() -> void:
	var S := _match(25, {"intro": true})
	var c0: int = S.craters.size()
	ok(S.intro.left == 0 and S.fighters[1].out and S.fighters[1].y == SimHorde.parkBh * SimHorde.BH_UNITS and S.fighters[1].state != "intro", "the intro asked for: a horde match starts flat, the away seat parked with no entrance (craters %d)" % c0)


## A place's power at the end of every tick, over a stretch of play by a pad that taps light at whoever is nearest.
func _powerRow() -> void:
	var S := _match(26)
	var above: int = 0
	for t in range(6000):
		var i := SimIntent.new()
		i.mode = 0
		i.light = t % 15 == 0
		_step(S, i)
		for k in range(SimHorde.seats, S.fighters.size()):
			if S.fighters[k].power > 0.0:
				above += 1
	ok(above == 0 and S.horde.felled > 0, "G7: a place's power is 0 at every tick's end (%d place-ticks above; %d felled)" % [above, S.horde.felled])


## The backstop: a run that reaches cap.seconds ends as Time (over 3, with its cue), whatever wave it is in. The cap is set to 40 s in memory.
func _timeRow() -> void:
	var d: Dictionary = SimHorde.data()
	var was = d.cap.seconds
	d.cap.seconds = 40
	var S := _match(28)
	var said: String = ""
	for t in range(4000):
		for e in _step(S):
			if e.type == "cue" and String(e.kind) == "horde_over":
				said = String(e.text)
		if SimCore.ended(S):
			break
	d.cap.seconds = was
	ok(S.horde.over == 3 and said == "time" and S.horde.t == 2400, "G3: the backstop ends a run as Time (over %d, said \"%s\", at run tick %d)" % [S.horde.over, said, S.horde.t])


## The roof send's start (SimHorde.start, rulings 2026-12-11 section 1c): with World's roof.json on, seat 0 begins on WorldBrunt.roofStart's spot,
## read from where it would begin with it off, at the same height over the ground, still; the away seat stays parked; the first tick moves
## it no further than a tick's flight. Off, it begins where it did.
func _roofStartRow() -> void:
	var was: bool = WorldBrunt.roofOn()
	WorldBrunt.setRoof(false)
	var A := _match(29)
	var a = A.fighters[0]
	var p: Dictionary = WorldBrunt.roofStart(A, a.x)
	var up: float = a.y - WorldTerrain.groundY(A, a.x)
	WorldBrunt.setRoof(true)
	var B := _match(29)
	var b = B.fighters[0]
	var at: bool = bool(p.ok) and b.x == float(p.x) and absf(b.y - maxf(WorldTerrain.groundY(B, b.x) + up, SimFighter.floorFor(B, b, b.x, 0.0))) < 1e-6 and b.vx == 0.0 and b.vy == 0.0
	var parked: bool = B.fighters[1].out and B.fighters[1].x == A.fighters[1].x and B.fighters[1].y == A.fighters[1].y
	var x0: float = b.x
	_step(B)
	var first: float = absf(SimWrap.sdx(x0, b.x))
	WorldBrunt.setRoof(false)   # (off again, not back to the data's: the row below is the switch off, whatever the data says)
	var C := _match(29)
	WorldBrunt.setRoof(was)
	ok(at and parked and first < 100.0, "the roof send's start: seat 0 begins on World's spot in match setup (x %d to %d, %d houses in reach), at its height, still; the away seat parked; the first tick moves it %.1f" % [int(a.x), int(b.x), int(p.get("houses", 0)), first])
	ok(C.fighters[0].x == a.x and C.fighters[0].y == a.y, "the roof send off: seat 0 begins where it did")


## Two seats in the fight (nobody's computer: a seat with one is away), on the rift arena, with these keys more.
func _two(more: Dictionary = {}) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"planetSize": "medium", "arena": RIFT.duplicate(true)})
	su.merge(more, true)
	SimCore.newMatch(S, 31, {"p1": false, "p2": false}, su)
	return S


func _at(S: SimState) -> Array:
	return [S.fighters[0].x, S.fighters[0].y, S.fighters[1].x, S.fighters[1].y]


## The furthest any pack body in the fight is from the nearer seat, along the ring, and how many are in.
func _packReach(S: SimState) -> Array:
	var far: float = 0.0
	var n: int = 0
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			continue
		n += 1
		far = maxf(far, minf(absf(SimWrap.sdx(S.fighters[0].x, f.x)), absf(SimWrap.sdx(S.fighters[1].x, f.x))))
	return [n, far]


## A ground picked by hand beats the town (Game Design, docs/design/where-a-fight-starts.md). Over the network "Surprise me" names its dealt kind in
## "startKind" too, so only "startPicked" true is a pick.
func _pickedRow() -> void:
	var was: bool = WorldBrunt.roofOn()
	WorldBrunt.setRoof(false)
	var A := _two()
	var ground: Array = _at(A)   # where the arena puts the two
	WorldBrunt.setRoof(true)
	var T := _two()
	var town: Array = _at(T)
	var gap: float = absf(SimWrap.sdx(ground[0], town[0]))
	ok(not T.fighters[0].out and not T.fighters[1].out and gap > 6000.0, "no pick, roof on: both seats move to the town, %.0f units off the arena's start, as before" % gap)
	ok(_at(_two({"startKind": "rift"})) == town and not SimHorde.picked({"startPicked": false}) and not SimHorde.picked({"startPicked": "yes"}) and not SimHorde.picked({"startPicked": 1}),
		"a startKind alone (a Surprise me over the network) is no pick, the town as before, and nor is a startPicked that is false or isn't true or false")
	var P := _two({"startKind": "rift", "startPicked": true})
	ok(_at(P) == ground and SimHash.stateHash(P).gameplay == SimHash.stateHash(A).gameplay, "picked rift, roof on: both seats start on the picked ground (x %.0f and %.0f), the state the roof-off match's" % [P.fighters[0].x, P.fighters[1].x])
	var t: int = 0
	while t < 1200 and _packReach(P)[0] == 0:
		_step(P)
		t += 1
	var first: Array = _packReach(P)
	var spawn: float = float(DirHorde._c().respawn.spawnBh) * DirBands.BH
	var past: float = 0.0
	for i in range(180):
		_step(P)
		past = maxf(past, _packReach(P)[1])
	ok(int(P.horde.wave) == 1 and first[0] > 0 and first[1] <= spawn + 100.0 and past <= spawn + 100.0 and absf(SimWrap.sdx(ground[0], P.fighters[0].x)) < 100.0,
		"the first wave comes to the picked ground: %d in at tick %d, no body further than %.0f from a seat in the next 3 seconds (the spawn distance is %.0f), the seats still there" % [first[0], t, maxf(first[1], past), spawn])
	var M = _inFight(P)
	var A0 = P.fighters[0]
	var best = null
	if M != null:   # the roof search looks from the body sent: over the seat, as high as a town start looks down from
		M.x = A0.x
		M.y = WorldTerrain.groundY(P, A0.x) + float(WorldBrunt.roofCfg().startUpBh) * DirBands.BH
		best = DirHorde._send(P, A0, M)
	ok(M != null and DirLaunch.roofWhy == "no house in reach" and String(best.name) != "ROOF SMASH", "no house in reach of a body sent over that ground: the send is no roof send (%s, sent %s)" % [DirLaunch.roofWhy, str(best.name) if best != null else "nothing"])
	var R := SimCore.createSim()
	var su: Dictionary = PLAYS.duplicate(true)
	su.merge({"planetSize": "medium", "arena": RIFT.duplicate(true), "startPicked": true})
	var rec := SimReplay.recorder(R, 31, {"p1": false, "p2": false}, su)
	for i in range(240):
		rec.step()
		R.out.fx.clear()
		R.out.feed.clear()
	var rp: Dictionary = rec.finish()
	var back: Dictionary = SimReplay.play(JSON.parse_string(JSON.stringify(rp)))
	ok(rp.setup.get("startPicked") == true and bool(back.ok), "the replay of a picked match carries the pick and plays back the same (%s)" % str(back.get("reason", "")))
	WorldBrunt.setRoof(was)


## The switch off: no horde state, the classic two.
func _offRow() -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 27, {"p1": false, "p2": true}, {"horde": false, "planet": 7, "touch": 2, "planetGen": 3})   # (off by the setup, whatever the data says)
	var none: bool = not S.hordeOn and S.horde == null and S.fighters.size() == 2
	for f in S.fighters:
		none = none and f.hd == null
	ok(none, "the switch off: no horde state, no horde body part, two fighters")


## Pile-On's new switches off (Game Design, rulings-2026-12-20: toughByWave, juggle, knock, charge, beams, energyOnFall, and section 4's
## host waves): these rows are the first size's, written before them, and Orb's state turns them on (Tools' trial rows). Off in the data,
## where each match's setup and the director's switches read them (the director's own forces are the data's in a fresh process).
func _npOff() -> void:
	var d: Dictionary = SimHorde.data()
	for key in ["toughByWave", "juggle", "knock", "charge", "beams", "energyOnFall"]:
		if d.get(key) is Dictionary:
			d[key]["enabled"] = false
	if d.get("play") is Dictionary:
		d.play["hostWaves"] = false
	SimHorde.jugOn_ = false   # (the setup's slot count reads it)


func _init() -> void:
	_npOff()
	neg = OS.get_cmdline_user_args().has("--negative-control")
	if neg:
		var d: Dictionary = SimHorde.data()
		d.blow.shot.light = 0.0
		d.blow.shot.heavy = 0.0
		_blastRow()
	else:
		_offRow()
		_blastRow()
		_energyRow()
		_wornRow()
		_pauseRow()
		_introRow()
		_powerRow()
		_timeRow()
		_roofStartRow()
		_pickedRow()
	print("HORDE BUILD: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
