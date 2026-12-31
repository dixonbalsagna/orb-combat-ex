extends SceneTree
## Brief 1 of the combat overhaul, grab and charges (Game Design, docs/design/grab-and-charges.md; Combat's review,
## docs/combat/grab-and-charges-review.md), behind interrupts.json grabCharge (DirInterrupt.grabChargeOn). Rows:
##   - the switch and its merge: off on main; every dotted path of both set blocks names a value that exists; on, they replace those values
##   - G1: where A is the catch, an A out of reach starts no tell: a miss at once, open catch.whiffOpen, and no lockout (missLockout false);
##     in the close band too; in the middle band A is still the taunt; with the switch off a tell starts
##   - G2: a full charge is grab-proof: a catch landing on it is a miss (open catch.whiffOpen), the charge lands later, at its plain worth
##     (no counter-hit); let go in the tell, its blow stops the grab as any blow does; before full, the grab still ties him up
##   - G3, G5, G6: the clinch ends by grapple.clinch.max; an attempt locks that fighter's next grab for grapple.lockout and a throw stops a
##     regrab for grapple.noRegrab; a hold-break is a plain throw (worth 1, noRegrab as any throw)
##   - C3: once full only a heavy, a launcher or a beam stops a charge (ADDED ROWS: the staged charges)
##   - C5: a brawl's end that is no blow, send or set piece doesn't end a charge: walked apart it goes on in place at half speed and,
##     let go, closes in by chargeClose and lands, or meets nothing past its reach; the rival's boost-away doesn't end it, his own does;
##     the rival's flight strike from the brawl meets it by weight (X and a late Y through the armour, B stops it); switch off, as today
##   - (c): a B let go from range between the first flash and full gives the first flash's price back; a paid charge handed into a brawl
##     pays and flashes once
##   - R4 by damage: a full charge flown in from range lands at least the full charge's worth in reach (within a few percent); a tap is
##     less; a release on time (sweet) is not less
##   - a B let go from range, full or not, and stopped on its way in, by a hit or by his own dodge, is spent: the Y or the tapped B he presses next is only that
##   - 2d: the stick plants at its dwell (12): a flick of 6 or less lunges at the crouch's end; one let go under 12 holds the crouch and lunges
##     on the release; one held to 12 plants then; charge_plant on the plant tick (B at 10, the stick at 12)
##   - G7: on Easy a player who holds three heavies in a row is grabbed in fewer than 15 of 100 tries; of the answers, grabs are fewer than
##     the rest; never a grab answering two holds running; it never steps in; its other answers are slip, give ground and guard (and Medium)
##   - computer matches (--matches=N, --ticks=T): no grab tell begins from outside the catch's reach; no fighter starts two inside lockout
##   - Combat's grapple moments, the switch on: the shape (catch, clinch, throw); blows beat grabs in the tell; a grab beats a guard, one
##     ahead; the throws by stick (down buries, up, across); the reversal; the tech; a stray voids the next pummel; the computer's throw pick
##     the same on as off; an A in the lockout is refused. (The perfect catch isn't built, grapple.gd's header.)
##   - C5 for the right stick and the beam's hold (rulings-2026-12-13.md section 1): each lives through a brawl's end, on its own clock; what stops a stick's charge still does; a charge lost with its brawl says so
##   - every charge lost outside a brawl says so once, on the same event, with one true cause (rulings-2026-12-13.md section 4; DirBrawl._ipLost, gcStopped): planted or carried, either hand, a row for each ending. What the rival did is a 2
##     (broken), nobody's blow a 3 (lost), his own doing a 0, which the pad says nothing to
##   - B let go on the very tick a brawl takes the charge goes, at each stage, into the rival's brawl and his flight strike
##   godot --headless --path . --script res://sim/director/tools/grab_charge_check.gd [-- --matches=6 --ticks=3600] [-- --ci] [-- --trial]
## --ci is CI's size: the computer's three holds 100 tries on Easy (G7's own row) and 20 on Medium, the switch-off comparison not run,
## the computer matches as at full size; every row as at full size, its counts scaled.
## The stages stand on open ground (_open): the first place from where a match starts with level, dry ground and no house near its line; --old-place leaves
## them where the match starts, as before. Both places are printed first, with what the first A outside a brawl was answered there.
## Ends on the verdict line.

var fails: int = 0
var matches: int = 6
var mticks: int = 3600
var trial: bool = false   # --trial: the data is in Orb's full state (tools/orb-state.mjs), so the switch is on in it; every row still sets the switch it is about
var quick: bool = false   # --quick: skip the computer's rows and the matches
var g7Tries: int = 100   # the computer's three holds on Medium (--ci: 20); Easy keeps 100, its G7 row being "fewer than 15 in 100"
var oldPlace: bool = false   # --old-place: the stages where the match starts, whatever stands there
var opens: Dictionary = {}   # a seed -> _open's place
var g7Off: bool = true   # the switch-off comparison, printed beside it (--ci: not run)


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
	print(("ok    " if c else "FAIL  ") + what)


## A staging: the player (slot 0, scripted) and the rival (slot 1) gapBh past striking distance, both free. cpu: the rival keeps its brain.
func _stage(seed: int, gapBh: float, cpu: bool, level: String = "medium") -> SimState:
	SimInputData.load_and_apply()
	DirAI.level = level
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, {"horde": false, "intro": false, "v2": [true, true]})
	var P = S.fighters[0]
	var C = S.fighters[1]
	var brain = C.ai
	C.ai = null
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	var at: Dictionary = {} if oldPlace else _open(S, seed)
	if at.get("moved", false):
		P.x = at.x
		P.y = SimFighter.floorFor(S, P, P.x, P.z)
	C.x = SimWrap.wrap(P.x + float(DirData.contact().offset) + gapBh * DirInterrupt.BH)
	C.y = P.y
	for _t in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	if cpu:
		C.ai = brain
	return S


## The houses standing on the fighters' line, as [from, to, top] from x: in units to the side, and the roof's height.
func _onLine(S: SimState, x: float) -> Array:
	var out: Array = []
	for b in S.buildings:
		if b.alive and SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
			var d: float = SimWrap.sdx(x, b.x)
			out.append([d + SimBox.lo, d + SimBox.hi, WorldStructures.baseY(S, b) + WorldStructures.curH(b)])
	return out


## Open ground for a stage: from where the match starts, a column at a time to the right, the first place with no house on the line from 5 body heights behind the player to 40 ahead, dry all the way,
## level within 0.3 body heights as far as 12 ahead and within 3 to the end. {"x", "moved", "tried"}; x stays the start's where there's none ("none").
func _open(S: SimState, seed: int) -> Dictionary:
	if opens.has(seed):
		return opens[seed]
	var bh: float = DirInterrupt.BH
	var x0: float = S.fighters[0].x
	var hs: Array = _onLine(S, x0)
	var out: Dictionary = {"x": x0, "moved": false, "tried": 0, "none": true}
	for k in range(SimConst.NC):
		var dx: float = float(k) * SimConst.COL
		var x: float = SimWrap.wrap(x0 + dx)
		var g: float = WorldTerrain.groundY(S, x)
		var good: bool = true
		for h in hs:
			for lap in [0.0, SimConst.W]:
				if float(h[0]) + lap - dx < 40.0 * bh and float(h[1]) + lap - dx > -5.0 * bh:
					good = false
		var q: int = -5
		while good and q <= 40:
			var xq: float = SimWrap.wrap(x + float(q) * bh)
			var gq: float = WorldTerrain.groundY(S, xq)
			good = absf(gq - g) <= (0.3 if q <= 12 else 3.0) * bh and not WorldTerrain.seaAt(S, xq) and WorldWater.surfaceAt(S, xq) <= gq + 1.0
			q += 1
		if good:
			out = {"x": x, "moved": k > 0, "tried": k + 1, "none": false}
			break
	opens[seed] = out
	return out


## Read only: a place's ground and houses, and what the first A outside a brawl (tick 2, side by side, as in _moment) was answered there, by the cues and the feed; then R7's heavy from 8 body heights. True when the A began a catch.
func _place(what: String, old: bool) -> bool:
	var was: bool = oldPlace
	oldPlace = old
	DirInterrupt.setGrabChargeForce(1)
	var bh: float = DirInterrupt.BH
	var S: SimState = _stage(11, 0.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var gs: Array = []
	for q in range(-2, 13, 2):
		gs.append(snappedf((WorldTerrain.groundY(S, SimWrap.wrap(P.x + float(q) * bh)) - P.y) / bh, 0.01))
	var hs: Array = []
	for h in _onLine(S, P.x):
		if float(h[0]) < 20.0 * bh and float(h[1]) > -10.0 * bh:
			hs.append([snappedf(float(h[0]) / bh, 0.1), snappedf(float(h[1]) / bh, 0.1), snappedf((float(h[2]) - P.y) / bh, 0.1)])
	print("  place, %s: planet generation %d, %d columns, x %.0f; in body heights: the rival %.2f to the side and %.2f up, striking distance %.2f, past it %.2f (a grab reaches %.2f), in reach %s, band %d; states %s and %s, z %.0f and %.0f; the ground from 2 behind to 12 ahead, every 2, over the player's feet %s, water over them %.2f; houses on the line [from, to, roof] %s; walls %s, dash through %s" % [
		what, S.planetGen, S.planetNC, P.x, SimWrap.sdx(P.x, C.x) / bh, (C.y - P.y) / bh, float(DirData.contact().offset) / bh, _gapBh(S), float(DirBrawl.cfg().give.get("lightReachBh", 0.6)), str(DirGrapple.inReach(P, C)), DirBands.band(P, C),
		String(P.state), String(C.state), P.z, C.z, str(gs), (WorldWater.surfaceAt(S, P.x) - P.y) / bh, str(hs), str(S.wallsOn), str(S.dashThroughOn)])
	var r := {}
	_play(S, 30, func(t, _S2, _r2):
		var i := SimIntent.new()
		i.context = t == 2
		return [i, SimIntent.new()], r)
	SimCore.dispose(S)
	var told: Array = []
	for e in r.ev:
		if String(e[1]) == "cue" and int(e[0]) >= 2 and told.size() < 8:
			told.append("%d %s %s by %d" % [int(e[0]), String(e[2]), String(e[3]), int(e[4])])
	var caught: bool = _has(r, "grapple_catch", "tell", 0)
	print("  place, %s: the first A at tick 2 %s; cues %s; feed %s" % [what, "begins a catch" if caught else "begins no catch", str(told), str(r.feed.slice(0, 4))])
	var h8: Dictionary = _range(8.0, 1, -1, 0)
	print("  place, %s: the rival's heavy from 8 body heights: a brawl at %d, lands at %d; feed %s" % [what, int(h8.cBrawl), int(h8.cLand), String(h8.fs).substr(0, 420)])
	DirInterrupt.setGrabChargeForce(-1)
	oldPlace = was
	return caught


## Read only: rows of tools/trial-switches.json as the data files hold them.
func _rowsNow(ids: Array) -> String:
	var out: Array = []
	var list = JSON.parse_string(FileAccess.get_file_as_string("res://tools/trial-switches.json"))
	for row in list.rows:
		if ids.has(row.id):
			var v = JSON.parse_string(FileAccess.get_file_as_string("res://" + String(row.file)))
			for k in row.path:
				v = v.get(k) if v is Dictionary else null
			out.append("%s %s" % [row.id, str(v)])
	return ", ".join(out)


func _gapBh(S: SimState) -> float:
	return (DirBands.dist(S.fighters[0], S.fighters[1]) - float(DirData.contact().offset)) / DirInterrupt.BH


## One tick's events: [type, kind, text, actor, attacker, victim, amount, n, x, reason, source, k].
func _evs(S: SimState) -> Array:
	var out: Array = []
	for e in S.out.fx:
		out.append([String(e.type), String(e.kind), String(e.text) if "text" in e else "", int(e.actor) if "actor" in e else -1, int(e.attacker) if "attacker" in e else -1, int(e.victim) if "victim" in e else -1, float(e.amount) if "amount" in e else 0.0, int(e.n) if "n" in e else 0, float(e.x) if "x" in e else 0.0, String(e.reason) if "reason" in e else "", String(e.source) if "source" in e else "", int(e.k) if "k" in e else 0])
	S.out.fx.clear()
	S.out.feed.clear()
	return out


## Plays `ticks` ticks: drive(t, S, r) -> [player's intent, rival's intent or null]; every event goes into r.ev as [t, ...].
func _play(S: SimState, ticks: int, drive: Callable, r: Dictionary) -> void:
	r["ev"] = []
	r["feed"] = []
	for t in range(ticks):
		var ij: Array = drive.call(t, S, r)
		SimCore.step(S, ij)
		for fd in S.out.feed:
			r.feed.append([t, String(fd.tag) + " " + String(fd.sub)])
		for e in _evs(S):
			r.ev.append([t] + e)
			if e[0] == "cue" and e[1] == "grapple_clinch" and e[2] == "start" and not r.has("t0"):
				r["t0"] = S.tick


func _has(r: Dictionary, kind: String, text: String = "", actor: int = -9) -> bool:
	return _first(r, kind, text, actor) >= 0


func _first(r: Dictionary, kind: String, text: String = "", actor: int = -9) -> int:
	for e in r.ev:
		if String(e[1]) == "cue" and String(e[2]) == kind and (text == "" or String(e[3]) == text) and (actor == -9 or int(e[4]) == actor):
			return int(e[0])
	return -1


func _cueN(r: Dictionary, kind: String, text: String) -> int:
	for e in r.ev:
		if String(e[1]) == "cue" and String(e[2]) == kind and String(e[3]) == text:
			return int(e[8])
	return 0


## ---------------------------------------------------------------- the charge staging
## The player holds B from tick 0 to `rel` in reach; the scripted rival presses `what` (A, light, medium (Y), heavy (B tapped)) at `at`.
func _charge(rel: int, what: String, at: Array, gcOn: int) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 0.0, false)
	var r := {"full": -1, "release": -1, "landed": -1, "dmg": 0.0}
	_play(S, 170, func(t, S2, r2):
		var i := SimIntent.new()
		i.sig = t == 0
		i.sigHeld = t < rel
		var j := SimIntent.new()
		if at.has(t):
			if what == "A":
				j.context = true
			elif what == "light":
				j.light = true
			elif what == "medium":
				j.heavy = true
			elif what == "heavy":
				j.sig = true
				j.sigHeld = true
		return [i, j], r)
	for e in r.ev:
		if e[1] == "cue" and e[2] == "charge_full" and e[4] == 0 and r.full < 0:
			r.full = e[0]
		elif e[1] == "cue" and e[2] == "blow" and e[3] == "release" and e[4] == 0 and r.release < 0:
			r.release = e[0]
		elif e[1] == "damage" and e[5] == 0 and e[6] == 1 and r.release >= 0 and r.landed < 0 and e[2] != "guard":
			r.landed = e[0]
			r.dmg = e[7]
	r["clinch"] = _has(r, "grapple_clinch", "start")
	r["miss"] = _first(r, "grapple_catch", "miss", 1)
	r["missN"] = _cueN(r, "grapple_catch", "miss")
	r["stopped"] = _has(r, "grapple_catch", "stopped")
	r["tell"] = _first(r, "grapple_catch", "tell", 1)
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


func _cline(what: String, r: Dictionary) -> void:
	print("      %s: full at %d, release at %d, lands at %d (%.1f); tell %d, clinch %s, miss at %d (n %d), stopped %s" % [what, int(r.full), int(r.release), int(r.landed), float(r.dmg), int(r.tell), str(r.clinch), int(r.miss), int(r.missN), str(r.stopped)])


## ---------------------------------------------------------------- the press staging (G1)
## The player's A at gapBh past striking distance: in a brawl (the rival's light starts one first) or from free. Returns what followed,
## and whether a second A, in reach, 30 ticks later starts a tell (no lockout from the miss).
func _reach(gapBh: float, inBrawl: bool, gcOn: int) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 0.0 if inBrawl else gapBh, false)
	var r := {}
	_play(S, 90, func(t, S2, r2):
		var i := SimIntent.new()
		var j := SimIntent.new()
		var P = S2.fighters[0]
		var C = S2.fighters[1]
		if inBrawl:
			j.light = t == 0
			if t == 21:
				C.x = SimWrap.wrap(P.x + SimMathx.jsign(SimWrap.sdx(P.x, C.x)) * (float(DirData.contact().offset) + gapBh * DirInterrupt.BH))
			i.context = t == 21
			if t == 21:
				r2["openAt"] = DirBrawl._now(S2)
		else:
			i.context = t == 0
		if t == 22:
			r2["open"] = DirBrawl._g(P, DirBrawl.OPEN_UNTIL) - DirBrawl._now(S2)
			r2["lock"] = DirGrapple._g(P, DirGrapple.LOCK) - S2.tick
		return [i, j], r)
	r["tellAt"] = _first(r, "grapple_catch", "tell", 0)
	r["missAt"] = _first(r, "grapple_catch", "miss", 0)
	r["missN"] = _cueN(r, "grapple_catch", "miss")
	r["far"] = _has(r, "lunge_light") or _has(r, "taunt")
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## ---------------------------------------------------------------- the grapple moments (Combat's nine)
## The player catches the rival in reach; the rival guards (one ahead) or not; then each of them presses A at the listed clinch ticks (from
## the tie-up), with the player's stick at `q` (1 up, 2 toward, 3 down) on his presses; extra: "lightInTell" (the rival's light in the
## tell), "techAt" (the rival's A that many ticks after the landing), "strayAt" (the player's A at that clinch tick), "again" (the player's
## A again at that tick from the start: the lockout).
func _moment(gcOn: int, guard: bool, pA: Array, cA: Array, q: int, extra: Dictionary = {}) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 0.0, false)
	var r := {}
	_play(S, 220, func(t, S2, r2):
		var i := SimIntent.new()
		var j := SimIntent.new()
		j.guard = guard and not r2.has("t0")
		i.context = t == 2 or (extra.has("again") and t == int(extra.again))
		var c0: int = int(r2.get("t0", -1))
		var ct: int = S2.tick + 1 - c0 if c0 >= 0 else -999
		if c0 >= 0:
			if pA.has(ct) or (extra.has("strayAt") and ct == int(extra.strayAt)):
				i.context = true
				i.my = 1.0 if q == 1 else (-1.0 if q == 3 else 0.0)
				i.mx = SimMathx.jsign(SimWrap.sdx(S2.fighters[0].x, S2.fighters[1].x)) if q == 2 else 0.0
			if cA.has(ct):
				j.context = true
				j.my = -1.0
		if extra.has("lightInTell") and t == int(extra.lightInTell):
			j.light = true
		if extra.has("techAt") and t == 2 + int(DirGrapple.cfg().catch.tell) + int(extra.techAt):
			j.context = true
		return [i, j], r)
	r["clinchStart"] = _first(r, "grapple_clinch", "start")
	r["endAt"] = -1
	r["endText"] = ""
	for e in r.ev:
		if e[1] == "cue" and e[2] == "grapple_end" and int(r.endAt) < 0:
			r.endAt = e[0]
			r.endText = String(e[3])
			r["endActor"] = int(e[4])
	r["stopped"] = _has(r, "grapple_catch", "stopped")
	r["voids"] = 0
	r["steps"] = 0
	for e in r.ev:
		if e[1] == "cue" and e[2] == "grapple_pummel" and e[4] == 0:
			if e[3] == "void":
				r.voids += 1
			elif e[3] == "step" or e[3] == "sharp":
				r.steps += 1
	r["stray"] = _has(r, "grapple_stray", "", 0)
	r["refused"] = ""
	for e in r.ev:
		if e[1] == "cue" and e[2] == "grapple_refused" and e[4] == 0 and r.refused == "":
			r.refused = String(e[3])
	r["openAfter"] = 0
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## ---------------------------------------------------------------- the charge at range (2b)
## The player presses B at dBh and holds it to `holdTo`; the scripted rival taps B at `cAt` (-1 never). Returns the ticks that matter.
func _range(dBh: float, gcOn: int, holdTo: int, cAt: int, dodgeAt: int = -1) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, dBh, false)
	var r := {}
	_play(S, 220, func(t, S2, r2):
		var i := SimIntent.new()
		i.sig = t == 0 and holdTo >= 0
		i.sigHeld = t < holdTo
		i.dodge = t == dodgeAt
		if t == 20:
			r2["move"] = DirStick.holdMove(S2, S2.fighters[0])
		if not r2.has("kis"):
			r2["kis"] = []
		(r2.kis as Array).append(S2.fighters[0].ki)   # his energy at each tick's start
		var j := SimIntent.new()
		if t == cAt:
			j.sig = true
			j.sigHeld = true
		return [i, j], r)
	r["pFull"] = -1
	r["pLand"] = -1
	r["cLand"] = -1
	r["pLunge"] = -1
	r["pLungeWind"] = -1
	r["pFly"] = -1
	r["pFlyN"] = -1
	r["cBrawl"] = -1
	r["pLunge2"] = -1
	r["pLunge2Wind"] = -1
	r["chgCues"] = 0
	r["plantAt"] = -1
	r["plantText"] = ""
	for e in r.ev:
		if e[1] == "cue" and e[2] == "charge_full" and e[4] == 0 and int(r.pFull) < 0:
			r.pFull = e[0]
		elif e[1] == "damage" and e[5] == 0 and e[6] == 1 and int(r.pLand) < 0 and e[2] != "guard":
			r.pLand = e[0]
			r["pDmg"] = e[7]
		elif e[1] == "damage" and e[5] == 1 and e[6] == 0 and int(r.cLand) < 0 and e[2] != "guard":
			r.cLand = e[0]
		elif e[1] == "cue" and (e[2] == "lunge_heavy" or e[2] == "lunge_light") and e[4] == 0 and int(r.pLunge) >= 0 and int(r.pLunge2) < 0:
			r.pLunge2 = e[0]
			r.pLunge2Wind = int(e[7])
		elif e[1] == "cue" and (e[2] == "lunge_heavy" or e[2] == "lunge_light") and e[4] == 0 and int(r.pLunge) < 0:
			r.pLunge = e[0]
			r.pLungeWind = int(e[7])
		elif e[1] == "cue" and e[2] == "charge_heavy" and e[4] == 0 and int(r.pFly) < 0:
			r.pFly = e[0]
			r.pFlyN = int(e[8])
		elif e[1] == "cue" and e[2] == "brawl_start" and int(r.cBrawl) < 0:
			r.cBrawl = e[0]
		if e[1] == "cue" and e[2] == "charge_plant" and e[4] == 0 and int(r.plantAt) < 0:
			r.plantAt = e[0]
			r.plantText = String(e[3])
		if e[1] == "cue" and e[2] == "windup" and e[3] == "charge" and e[4] == 0:
			r.chgCues = int(r.chgCues) + 1   # the first flash's price, said once each time it is taken
	var fs: String = ""
	for fd in r.feed:
		fs += String(fd[1]) + "|"
	r["fs"] = fs
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


func _rline(what: String, r: Dictionary) -> void:
	print("      %s: lunge %d (crouch %d), again %d (crouch %d), in place %s, move %.2f at t20, full %d, flies %d (n %d), lands %d; the rival's blow lands %d, a brawl at %d" % [what, int(r.pLunge), int(r.pLungeWind), int(r.pLunge2), int(r.pLunge2Wind), str(String(r.fs).contains("CHARGES IN PLACE")), float(r.get("move", 1.0)), int(r.pFull), int(r.pFly), int(r.pFlyN), int(r.pLand), int(r.cLand), int(r.cBrawl)])


## B held at 8 bh and let go at `rel` (50: past full; 38: short of it; charged false: never pressed), stopped on the first tick of its flight by `stop` ("hit": a 4-tick stagger; "dodge": his own), then one tap of `btn` ("y" or "b") ten
## ticks after the release: when that tap's brawl began and what its blow did.
func _spent(charged: bool, stop: String, btn: String, rel: int) -> Dictionary:
	DirInterrupt.setGrabChargeForce(1)
	var S: SimState = _stage(11, 8.0, false)
	var P = S.fighters[0]
	var r := {"cut": -1}
	_play(S, 170, func(t, _S2, r2):
		var i := SimIntent.new()
		i.sig = (charged and t == 0) or (btn == "b" and t == rel + 10)
		i.sigHeld = (charged and t < rel) or (btn == "b" and t == rel + 10)
		i.heavy = btn == "y" and t == rel + 10
		i.heavyHeld = i.heavy
		if charged and int(r2.cut) < 0 and t > rel and P.rush != null:
			r2["cut"] = t
			if stop == "dodge":
				i.dodge = true
			else:
				P.stunTicks = 4
		return [i, SimIntent.new()], r)
	r["began"] = -1
	r["dmg"] = 0.0
	for e in r.ev:
		if e[1] == "cue" and e[2] == "brawl_start" and int(r.began) < 0:
			r.began = e[0]
		elif e[1] == "damage" and e[5] == 0 and e[6] == 1 and e[2] != "impact" and float(r.dmg) == 0.0:
			r.dmg = e[7]
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## ---------------------------------------------------------------- 2d: the stick at range
## The player's strike stick flicked toward the rival at dBh and held to `holdTo`: when he started to move, the plant cue, his speed share at
## tick 9, whether he charged in place.
func _stickRange(dBh: float, holdTo: int) -> Dictionary:
	DirInterrupt.setGrabChargeForce(1)
	var S: SimState = _stage(11, dBh, false)
	var r := {"x0": S.fighters[0].x}
	_play(S, 120, func(t, S2, r2):
		var i := SimIntent.new()
		i.rsStart = t == 0
		i.rsHeld = t < holdTo
		i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(S2.fighters[0].x, S2.fighters[1].x) >= 0.0 else SimStrikeRead.LEFT
		i.rsRelease = t == holdTo
		i.rsLevel = 1 if t >= 12 else 0
		if t == 9:
			r2["move9"] = DirStick.holdMove(S2, S2.fighters[0])
		if not r2.has("moved") and absf(SimWrap.sdx(float(r2.x0), S2.fighters[0].x)) > 8.0:
			r2["moved"] = t
		return [i, SimIntent.new()], r)
	r["plantAt"] = -1
	r["plantText"] = ""
	for e in r.ev:
		if e[1] == "cue" and e[2] == "charge_plant" and e[4] == 0 and int(r.plantAt) < 0:
			r.plantAt = e[0]
			r.plantText = String(e[3])
	var fs: String = ""
	for fd in r.feed:
		fs += String(fd[1]) + "|"
	r["inPlace"] = fs.contains("CHARGES IN PLACE")
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## ---------------------------------------------------------------- C5: a brawl's end doesn't end a charge
## The player holds B in reach from tick 0 to `rel`; at `at` the brawl ends by `how`: "walk" (the rival put tpBh past striking distance:
## the pair apart), "left" (the rival boosts away), "x", "y", "b" (the rival's flight strike: LT and that button on one tick), "self"
## (the player boosts away). What was said, whether the charge went on, and where it landed after the release.
func _outlive(gcOn: int, how: String, at: int, rel: int, tpBh: float = 5.5) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 0.0, false)
	var r := {"move": 1.0, "ip": false}
	_play(S, 200, func(t, S2, r2):
		var P = S2.fighters[0]
		var C = S2.fighters[1]
		var toP: float = SimMathx.jsign(SimWrap.sdx(C.x, P.x))
		var i := SimIntent.new()
		i.sig = t == 0
		i.sigHeld = t < rel
		var j := SimIntent.new()
		if t == at:
			if how == "walk":
				C.x = SimWrap.wrap(P.x - toP * (float(DirData.contact().offset) + tpBh * DirInterrupt.BH))
			elif how == "left":
				j.dodge = true
				j.mx = -toP
			elif how == "self":
				i.dodge = true
				i.mx = toP   # away from the rival, who stands on his other side
			else:
				j.dodge = true
				j.mx = toP
				j.light = how == "x"
				j.heavy = how == "y"
				j.sig = how == "b"
				j.sigHeld = how == "b"
		if (how == "x" or how == "y" or how == "b") and t >= at and t < at + 40:
			j.stanceMask = 8   # LT held
			j.dodgeHeld = true   # the finger on LT (Controls' dodgeHeld)
		if t == at + 4:
			r2["ip"] = DirBrawl.inPlace(P)
			r2["move"] = DirStick.holdMove(S2, P)
		return [i, j], r)
	r["landAt"] = -1
	r["landDmg"] = 0.0
	r["why"] = ""
	r["cHit"] = -1
	for e in r.ev:
		if e[1] == "damage" and e[5] == 0 and e[6] == 1 and e[2] != "guard" and int(e[0]) >= rel and int(r.landAt) < 0:
			r.landAt = e[0]
			r.landDmg = e[7]
		elif e[1] == "damage" and e[5] == 1 and e[6] == 0 and int(e[0]) >= at and int(r.cHit) < 0:
			r.cHit = e[0]
		elif e[1] == "cue" and e[2] == "brawl_end" and String(r.why) == "":
			r.why = String(e[3])
	var fs: String = ""
	for fd in r.feed:
		fs += String(fd[1]) + "|"
	r["fs"] = fs
	r["carried"] = fs.contains("the brawl ended, the charge didn't")
	r["holds"] = fs.contains("S CHARGE HOLDS")
	r["meets"] = fs.contains("MEETS NOTHING")
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


func _oline(what: String, r: Dictionary) -> void:
	print("      %s: the brawl ends %s, the charge goes on %s (in place %s, move %.2f), the rival's blow at %d, holds %s, lands at %d (%.1f), meets nothing %s" % [what, String(r.why), str(r.carried), str(r.ip), float(r.move), int(r.cHit), str(r.holds), int(r.landAt), float(r.landDmg), str(r.meets)])


## C5 for the right stick (Game Design, rulings-2026-12-13.md section 1), and the beam's hold: the player holds it in reach from tick 0 (the beam from 10: the rival's light starts that brawl) to `rel`; at `at` the brawl ends
## by `how`: "apart" (the rival put 4.5 bh past striking distance), "left", "x", "y", "b" (as _outlive's), "self" (the player's own boost-away). `then`, 10 ticks on: "light", "medium", "heavy", "grab" (the rival back in reach, that press),
## "dodge", "guard" (the player's own), "near" or "far" (the rival to 2.5 or 3.5 bh, either side of firstBh), "" nothing.
func _keepStick(gcOn: int, how: String, at: int, rel: int, then: String = "", beam: bool = false) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 0.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var r := {"ip": false, "move": 1.0, "reason": "", "held": false}
	var t0: int = 10 if beam else 0
	_play(S, rel + 45, func(t, S2, r2):
		var toP: float = SimMathx.jsign(SimWrap.sdx(C.x, P.x))
		var place: Callable = func(bh: float) -> void: C.x = SimWrap.wrap(P.x - toP * (float(DirData.contact().offset) + bh * DirInterrupt.BH))
		var i := SimIntent.new()
		i.rsStart = t == t0
		i.rsHeld = t >= t0 and t < rel
		i.rsDir = SimStrikeRead.RIGHT if toP < 0.0 else SimStrikeRead.LEFT
		i.rsRelease = t == rel
		i.rsLevel = 3 if t - t0 >= 46 else (2 if t - t0 >= 28 else (1 if t - t0 >= 12 else 0))
		var j := SimIntent.new()
		if beam:
			i.rsMask = DirStick.RB if t >= t0 and t <= rel else 0
			i.stanceMask = DirStick.RB if t >= t0 - 2 and t <= rel else 0
			j.light = t == 0
		if t == at:
			if how == "apart":
				place.call(4.5)
			elif how == "self":
				i.dodge = true
				i.mx = toP
			else:
				j.dodge = true
				j.mx = -toP if how == "left" else toP
				j.light = how == "x"
				j.heavy = how == "y"
				j.sig = how == "b"
				j.sigHeld = how == "b"
		if (how == "x" or how == "y" or how == "b") and t >= at and t < at + 40:
			j.stanceMask = 8
			j.dodgeHeld = true
		if then != "" and t == at + 10:
			if then == "near" or then == "far":
				place.call(2.5 if then == "near" else 3.5)
			elif then != "dodge" and then != "guard":
				place.call(0.0)
		if t == at + 11:
			j.light = then == "light"
			j.heavy = then == "medium"
			j.sig = then == "heavy"
			j.context = then == "grab"
			i.dodge = then == "dodge"
			i.guard = then == "guard"
			i.guardPress = then == "guard"
		if t == at + 4:
			r2["ip"] = DirBrawl.inPlace(P)
			r2["move"] = DirStick.holdMove(S2, P)
			r2["held"] = DirStick._g(P, DirStick.ST_ON) == 3 and P.beamCharge != null
		return [i, j], r)
	r["landAt"] = -1
	r["landDmg"] = 0.0
	r["tookAt"] = -1
	r["took"] = 0.0
	r["why"] = ""
	var stages: Array = []
	var starts: int = 0
	for e in r.ev:
		if e[1] == "damage" and e[2] != "impact" and e[2] != "guard" and e[5] == 0 and e[6] == 1 and int(r.landAt) < 0:
			r.landAt = e[0]
			r.landDmg = e[7]
		elif e[1] == "damage" and e[5] == 1 and e[6] == 0 and int(e[0]) >= at and int(r.tookAt) < 0:
			r.tookAt = e[0]
			r.took = e[7]
		elif e[1] == "cue" and e[2] == "brawl_end" and String(r.why) == "":
			r.why = String(e[3])
		elif e[1] == "cue" and e[2] == "stick_stage" and e[4] == 0:
			stages.append([int(e[0]), String(e[3])])
		elif e[1] == "cue" and e[2] == "stick_start" and e[4] == 0:
			starts += 1
	r["stages"] = stages
	r["starts"] = starts
	r["plant"] = _cueAt(r, "charge_plant", at)
	r["fired"] = _first(r, "beam_fire", "", 0)
	r["clinch"] = _has(r, "grapple_clinch", "start")
	r["reason"] = _why(r, at)
	var fs: String = ""
	for fd in r.feed:
		fs += String(fd[1]) + "|"
	r["fs"] = fs
	r["carried"] = fs.contains("the stick's charge didn't")
	r["meets"] = fs.contains("MEETS NOTHING")
	r["drops"] = fs.contains("DROPS THE CHARGE")
	r["counters"] = fs.contains("COUNTERS THE FLIGHT STRIKE")
	r["left"] = DirStick._g(P, DirStick.ST_PEND) != 0 or DirStick._g(P, DirStick.ST_ON) != 0 or DirBrawl.inPlace(P)   # anything left over once it's all done
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## The right stick's charge planted at 8 bh from a lunge and held to 60; at `at` the rival, put in reach, begins a brawl with a light. What the stick was told, and what it landed.
func _planted(at: int) -> Dictionary:
	DirInterrupt.setGrabChargeForce(1)
	var S: SimState = _stage(11, 8.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var r := {"ip": false}
	_play(S, 110, func(t, _S2, r2):
		var toC: float = SimMathx.jsign(SimWrap.sdx(P.x, C.x))
		var i := SimIntent.new()
		var j := SimIntent.new()
		i.rsStart = t == 0
		i.rsHeld = t < 60
		i.rsRelease = t == 60
		i.rsDir = SimStrikeRead.RIGHT if toC >= 0.0 else SimStrikeRead.LEFT
		i.rsLevel = 3 if t >= 46 else (2 if t >= 28 else (1 if t >= 12 else 0))
		if t == at - 1:
			r2["ip"] = DirBrawl.inPlace(P)
			C.x = SimWrap.wrap(P.x + toC * float(DirData.contact().offset))
		j.light = t == at
		return [i, j], r)
	r["told"] = []
	r["began"] = -1
	r["landAt"] = -1
	r["landDmg"] = 0.0
	r["stages"] = []
	for e in r.ev:
		if String(e[1]) == "damage" and int(e[5]) == 0 and int(e[6]) == 1 and String(e[2]) != "impact" and int(r.landAt) < 0:
			r["landAt"] = int(e[0])
			r["landDmg"] = float(e[7])
		elif String(e[1]) == "cue" and String(e[2]) == "stick_refused" and int(e[4]) == 0:
			(r.told as Array).append(String(e[11]))
		elif String(e[1]) == "cue" and String(e[2]) == "stick_stage" and int(e[4]) == 0:
			(r.stages as Array).append([int(e[0]), String(e[3])])
		elif String(e[1]) == "cue" and String(e[2]) == "brawl_start" and int(r.began) < 0:
			r["began"] = int(e[0])
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## The source of the player's cue `kind` on tick t, or "".
func _cueAt(r: Dictionary, kind: String, t: int) -> String:
	for e in r.ev:
		if String(e[1]) == "cue" and String(e[2]) == kind and int(e[0]) == t and int(e[4]) == 0:
			return String(e[3]) + " " + String(e[11])
	return ""


## The reason on the end of the player's wind-up at or after tick t (DirBrawl._wEnd): what took a charge that was lost.
func _why(r: Dictionary, t: int) -> String:
	for e in r.ev:
		if String(e[1]) == "cue" and String(e[2]) == "windup" and String(e[3]) == "end" and int(e[0]) >= t and int(e[4]) == 0:
			return String(e[10])
	return ""


## ... with its number: "k reason".
func _whyK(r: Dictionary, t: int) -> String:
	for e in r.ev:
		if String(e[1]) == "cue" and String(e[2]) == "windup" and String(e[3]) == "end" and int(e[0]) >= t and int(e[4]) == 0:
			return "%d %s" % [int(e[12]), String(e[10])]
	return ""


func _kline(what: String, r: Dictionary) -> void:
	print("      %s: ends %s, goes on %s (in place %s, move %.2f, plant '%s'), stages %s, took %.1f at %d, lands %.1f at %d, meets nothing %s, drops %s, reason '%s', left over %s" % [what, String(r.why), str(r.carried), str(r.ip), float(r.move), String(r.plant), str(r.stages), float(r.took), int(r.tookAt), float(r.landDmg), int(r.landAt), str(r.meets), str(r.drops), String(r.reason), str(r.left)])


## Which of a brawl's endings keep a stick's charge held in it, asked one by one of the same held charge (DirBrawl._gcCarry): [kept, not kept].
func _endings(gcOn: int) -> Array:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 0.0, false)
	var r := {}
	_play(S, 30, func(t, S2, r2):
		var i := SimIntent.new()
		i.rsStart = t == 0
		i.rsHeld = true
		i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(S2.fighters[0].x, S2.fighters[1].x) >= 0.0 else SimStrikeRead.LEFT
		return [i, SimIntent.new()], r)
	var yes: Array = []
	var no: Array = []
	for why in ["flight", "signature", "left", "burst", "apart", "walk", "idle", "zip", "beam", "launch", "knockback", "perfect_block", "reversal", "break", "finisher", "double", "countered"]:
		if DirBrawl._gcCarry(S, S.fighters[0], why):
			yes.append(why)
		else:
			no.append(why)
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return [yes, no]


## A charge held outside a brawl (hand "b" or "stick"; carried out of one that ended at 30, or planted at 8 bh from the start), ended at tick LOSE_AT by `how`. Every end of the player's wind-up from then on: [[tick, k, reason], ...],
## with what the pad says to each and whether anything's left.
const LOSE_AT: int = 45

## `early`: for "wayStrike", how many ticks before LOSE_AT the rival's flight strike is pressed.
func _lose(hand: String, carried: bool, how: String, early: int = 0) -> Dictionary:
	DirInterrupt.setGrabChargeForce(1)
	var S: SimState = _stage(11, 0.0 if carried else 8.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var r := {"ip": false}
	var rel: int = LOSE_AT if how == "go" or how == "far" or how == "reach" or how.begins_with("way") else 120
	var gc: Dictionary = DirInterrupt.gcCharge()
	var outl: bool = bool(gc.get("outlivesBrawl", false))
	if how == "exchangeOff":
		gc["outlivesBrawl"] = false   # (the one way an exchange of the rival's ends a held charge itself: C5 off)
	var bT: int = 31 if carried else 24   # the rival's beam: its hold starts here, so it touches him a little after LOSE_AT
	if how == "beam":
		DirBeamSpace.setForce(1)   # the beam that flies (a trial row, off on main): its touch is what ends a charge
	var bH: int = int(DirBeamMove.cfg().stageTicks[0]) + 2
	_play(S, 150, func(t, S2, r2):
		var toC: float = SimMathx.jsign(SimWrap.sdx(P.x, C.x))
		var place: Callable = func(bh: float) -> void: C.x = SimWrap.wrap(P.x + toC * (float(DirData.contact().offset) + bh * DirInterrupt.BH))
		var i := SimIntent.new()
		var j := SimIntent.new()
		var at: bool = t == LOSE_AT
		if hand == "b":
			i.sig = t == 0
			i.sigHeld = t < rel and (how != "another" or t < LOSE_AT)
		else:
			var cut: bool = (how == "dodge" or how == "guard" or how == "back") and t >= LOSE_AT   # his left hand takes it back: the pad sends rsCancel with either, and the hold is over (layout.gd)
			i.rsStart = t == 0
			i.rsHeld = t < rel and not cut
			i.rsRelease = t == rel and not cut
			i.rsCancel = cut and at
			i.rsDir = SimStrikeRead.RIGHT if toC >= 0.0 else SimStrikeRead.LEFT
			i.rsLevel = 3 if t >= 46 else (2 if t >= 28 else (1 if t >= 12 else 0))
		if carried and t == 30:
			place.call(4.5)
		if t == LOSE_AT - 1:
			r2["ip"] = DirBrawl.inPlace(P)
			if how == "press":
				place.call(0.0)
			elif how == "far":
				place.call(22.0)   # past the middle band: let go, he flies in as the far charge
			elif how == "reach":
				place.call(12.0)
			elif carried and (how == "go" or how.begins_with("way")):
				place.call(2.8)   # inside what a stage 2 release closes (chargeClose.firstBh)
		if at:
			match how:
				"dodge", "guard":
					i.dodge = how == "dodge"
					i.guardPress = how == "guard"
					i.guard = how == "guard"
				"strike":
					i.dodge = true
					i.light = true
					i.mx = toC
				"press":
					i.light = true
				"another":
					i.sig = true
					i.sigHeld = true
				"driver":
					i.special = 1
				"back":
					i.rsCancel = true   # the pad's own, with no guard or dodge: a struggle takes the stick (layout.gd _right_hand)
					i.rsHeld = false
				"exchangeOff":
					DirExchange.ownBeam = true   # (sig-off-face: the rival's signature is its stick's own beam; a face "sig" is the plain B)
					r2["sig"] = DirExchange._start(S2, C, "sig")
					DirExchange.ownBeam = false
				"burst":
					DirInterrupt.burst(S2, P)
				"stagger":
					P.stunTicks = 20   # nobody's blow
				"hit":
					SimDamage.hit(S2, null, C, P, 5.0, {"kind": "blast"})
					P.stunTicks = 20
				"transform":
					i.transform = true
					P.act.formReady = true
					S2.pause.bank = 0   # its live version: nothing pauses, and it holds him still
				"caught":
					P.state = "locked"
				"launch":
					SimDir.doLaunch(S2, C, P, {"ux": -toC * 0.9, "uy": 0.5}, 900.0)
				"ko":
					SimDamage.ko(S2, C, P)
		if how.begins_with("way") and t > LOSE_AT and P.rush != null and not r2.has("cut"):
			r2["cut"] = t   # on his way in
			match how:
				"way":
					P.stunTicks = 20
				"wayHit":
					SimDamage.hit(S2, null, C, P, 5.0, {"kind": "blast"})
					P.stunTicks = 20
				"wayFin":
					DirExchange._shotFinisher(S2, C, P)
				"wayDodge":
					i.dodge = true
				"wayShot":
					var sh = SimShots.fire(S2, 1, String(DirInterrupt.data().blast.heavy.kind), {"x": P.x + toC * 60.0, "y": P.y + SimShots.chest, "ux": -toC, "uy": 0.0})
					sh.power = 99.0   # a charged shot's, whatever the data's scale: a heavy, which stops a B on its way (DirBrawl.lungeShot)
					SimDir.blastHit(S2, sh, P)   # it meets him now: what a shot's contact calls
					sh.dead = true
				"waySig":
					DirExchange.ownBeam = true   # (sig-off-face: the rival's signature is its stick's own beam; a face "sig" is the plain B)
					r2["sig"] = DirExchange._start(S2, C, "sig")
					DirExchange.ownBeam = false
				"wayLost":
					P.rush = null
				"wayGone":
					SimDir.doLaunch(S2, P, C, {"ux": toC * 0.9, "uy": 0.5}, 900.0)
		if how == "wayStrike" and t >= LOSE_AT - early and t < LOSE_AT - early + 40:
			j.dodge = t == LOSE_AT - early
			j.light = t == LOSE_AT - early
			j.mx = -toC if t == LOSE_AT - early else 0.0
			j.stanceMask = 8
			j.dodgeHeld = true
		if how == "beam" and t >= bT and t <= bT + bH:
			j.rsStart = t == bT
			j.rsHeld = t < bT + bH
			j.rsRelease = t == bT + bH
			j.rsMask = DirStick.RB
			j.stanceMask = DirStick.RB
			j.rsDir = SimStrikeRead.LEFT if toC >= 0.0 else SimStrikeRead.RIGHT
			j.rsAim = DirBeamSpace.sectorTo(S2, C, P)
		return [i, j], r)
	var ends: Array = []
	var pad: Array = []
	var told: Array = []   # what the stick's own cue said (stick_refused): one loss is said once
	for e in r.ev:
		if String(e[1]) == "cue" and String(e[2]) == "windup" and String(e[3]) == "end" and int(e[4]) == 0:
			ends.append([int(e[0]), int(e[12]), String(e[10])])
			var x := SimState.FxEvent.new()
			x.type = "cue"
			x.kind = "windup"
			x.text = "end"
			x.source = String(e[11])
			x.actor = 0.0
			x.k = float(e[12])
			for q in SimHaptics.charge_lost_requests(x):
				pad.append(String(q.kind))
		elif String(e[1]) == "cue" and String(e[2]) == "stick_refused" and int(e[4]) == 0:
			told.append(String(e[11]))
	r["ends"] = ends
	r["pad"] = pad
	r["told"] = told
	r["hit"] = 0.0
	for e in r.ev:
		if String(e[1]) == "damage" and int(e[5]) == 0 and int(e[6]) == 1 and String(e[2]) != "impact" and float(r.hit) == 0.0:
			r["hit"] = float(e[7])
	r["left"] = DirBrawl.inPlace(P) or DirStick.carried(P) or (DirBrawl._hvG(P, DirBrawl.GC_IPK) & DirBrawl.GC_BGO) != 0
	gc["outlivesBrawl"] = outl
	DirBeamSpace.setForce(-1)
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## B planted at 8 bh from tick 0, the rival's `how` pressed at `at` ("light": he's put in reach first; "strike": his flight strike X from where he is), and B let go `off` ticks after the tick a brawl takes the charge (off -1: never, only
## to find that tick; `hand` is it, known from the run before).
func _handTick(how: String, at: int, hand: int, off: int) -> Dictionary:
	DirInterrupt.setGrabChargeForce(1)
	var S: SimState = _stage(11, 8.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var r := {}
	_play(S, 170, func(t, _S2, _r2):
		var toC: float = SimMathx.jsign(SimWrap.sdx(P.x, C.x))
		var i := SimIntent.new()
		var j := SimIntent.new()
		i.sig = t == 0
		i.sigHeld = hand < 0 or t < hand + off
		if how == "light":
			if t == at - 1:
				C.x = SimWrap.wrap(P.x + toC * float(DirData.contact().offset))
			j.light = t == at
		elif t >= at and t < at + 40:
			j.dodge = t == at
			j.light = t == at
			j.mx = -toC if t == at else 0.0
			j.stanceMask = 8
			j.dodgeHeld = true
		return [i, j], r)
	r["hand"] = -1
	r["dmg"] = 0.0
	r["land"] = -1
	r["ends"] = []
	for fd in r.feed:
		if int(r.hand) < 0 and String(fd[1]).contains("CHARGE GOES ON in the brawl, from the press"):
			r["hand"] = int(fd[0])
	for e in r.ev:
		if String(e[1]) == "damage" and int(e[5]) == 0 and int(e[6]) == 1 and String(e[2]) != "impact" and int(r.land) < 0:
			r["land"] = int(e[0])
			r["dmg"] = float(e[7])
		elif String(e[1]) == "cue" and String(e[2]) == "windup" and String(e[3]) == "end" and int(e[4]) == 0:
			(r.ends as Array).append([int(e[0]), int(e[12]), String(e[10])])
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## A charge held in a brawl (hand "b" or "stick") and let go at `rel`, the rival 1.5 bh past striking distance then, so the blow has a way to go; `d` ticks later (or before) he goes by `how`: "apart" (put `bh` away, and the brawl ended as it ends
## when they drift apart), "strike" (his flight strike X), "dodge" (LT, the stick away), "boost" (the boost, the stick away), "flat" (LT held as a pad sends it: the dodge, the boost and the dash), "burst", "" (he stays); he keeps the stick away. follow: the player flies at him from then on. What it landed, what he landed, how the player's wind-up ended, for how long
## he was open, and how far off the rival was at the release.
## tier: his own (at base the stick has two stages, so stage 3 is a higher tier's).
## trace: each tick from the release on, as it ended, goes into r.trace (_chaseTick); it changes nothing.
## brawl.chargeClose.lastStep in the data the grab charge plays by (docs/director/pending/charge-last-step); what it was.
func _lastStep(on: bool) -> bool:
	DirInterrupt.setGrabChargeForce(1)
	var cc: Dictionary = DirBrawl.cfg().chargeClose
	var was: bool = bool(cc.get("lastStep", false))
	cc["lastStep"] = on
	DirInterrupt.setGrabChargeForce(-1)
	return was


func _chase(hand: String, rel: int, how: String, d: int, bh: float = 0.0, tier: float = 1.0, follow: bool = false, trace: bool = false, gcOn: int = 1) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 0.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	P.tier = tier
	var r := {"gap": 0.0}
	_play(S, rel + 90, func(t, S2, r2):
		if trace and t > rel:
			r2["trace"] = (r2.get("trace", []) as Array) + [_chaseTick(S2, t - 1)]
		var toC: float = SimMathx.jsign(SimWrap.sdx(P.x, C.x))
		var i := SimIntent.new()
		var j := SimIntent.new()
		var place: Callable = func(far: float) -> void: C.x = SimWrap.wrap(P.x + toC * (float(DirData.contact().offset) + far * DirInterrupt.BH))
		if hand == "b":
			i.sig = t == 0
			i.sigHeld = t < rel
		else:
			i.rsStart = t == 0
			i.rsHeld = t < rel
			i.rsRelease = t == rel
			i.rsDir = SimStrikeRead.RIGHT if toC >= 0.0 else SimStrikeRead.LEFT
			i.rsLevel = 3 if t >= 46 else (2 if t >= 28 else (1 if t >= 12 else 0))
		if t == mini(rel, rel + d) - 1 and d >= 0:
			place.call(1.5)
		if t == rel - 1:
			r2["gapWas"] = _gapBh(S2)
		if t == rel:
			r2["gap"] = _gapBh(S2)
		if t == rel + d:
			match how:
				"apart":
					place.call(bh)
					if DirBrawl.exOf(S2) != null:
						DirBrawl.end(S2, DirBrawl.exOf(S2), "apart")
				"strike":
					j.dodge = true
					j.light = true
					j.mx = -toC
				"dodge", "flat":
					j.dodge = true
				"burst":
					DirInterrupt.burst(S2, C)
		if (how == "dodge" or how == "boost" or how == "flat") and t >= rel + d:
			j.mx = toC
			j.sprint = how != "dodge"
			j.dash = how == "flat"
			r2["gaps"] = (r2.get("gaps", []) as Array) + [_gapBh(S2)]
		if follow and t >= rel + d:
			i.mx = toC
		if how == "strike" and t >= rel + d and t < rel + d + 40:
			j.stanceMask = 8
			j.dodgeHeld = true
		return [i, j], r)
	r["land"] = -1
	r["dmg"] = 0.0
	r["took"] = 0.0
	r["ends"] = []
	r["why"] = ""
	r["open"] = 0
	r["miss"] = ""   # what the miss cue said: a blow that falls short in a brawl says it there, and its wind-up's end has no word
	for e in r.ev:
		if String(e[1]) == "cue" and String(e[2]) == "miss" and int(e[4]) == 0:
			r["miss"] = "'%s' at %d, open %d ticks" % [String(e[3]), int(e[0]), int(e[8])]
		if String(e[1]) == "damage" and int(e[5]) == 0 and int(e[6]) == 1 and String(e[2]) != "impact" and int(r.land) < 0 and int(e[0]) >= rel:
			r["land"] = int(e[0])
			r["dmg"] = float(e[7])
		elif String(e[1]) == "damage" and int(e[5]) == 1 and int(e[6]) == 0:
			r["took"] = float(r.took) + float(e[7])
		elif String(e[1]) == "cue" and String(e[2]) == "windup" and String(e[3]) == "end" and int(e[4]) == 0:
			(r.ends as Array).append([int(e[0]), int(e[12]), String(e[10])])
		elif String(e[1]) == "cue" and String(e[2]) == "brawl_end" and String(r.why) == "":
			r["why"] = String(e[3])
		elif String(e[1]) == "cue" and String(e[2]) == "miss" and String(e[3]) == "dodged" and int(e[4]) == 0:
			r["open"] = int(e[8])
	r["left"] = DirBrawl.inPlace(P) or DirStick.carried(P) or (DirBrawl._hvG(P, DirBrawl.GC_IPK) & DirBrawl.GC_BGO) != 0 or DirBrawl._hvG(P, DirBrawl.GC_LM) != 0
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## One tick of a charge on its way, as it ended, for a row that went wrong: where the two stand (body units along the ring and up, the rival less the player), the floor under each less the player's own floor, the
## fight they're in, and the blow's own numbers: the ticks to its contact, the reach it was given, and whether a last step still carries the player in.
func _chaseTick(S: SimState, t: int) -> String:
	var P = S.fighters[0]
	var C = S.fighters[1]
	var ex = DirBrawl.exOf(S)
	var said: String = "tick %d: %.1f across, %.1f up (%.2f bh past striking distance); floor under the rival %.1f, the player %.1f over the floor; " % [t, absf(SimWrap.sdx(P.x, C.x)), C.y - P.y, _gapBh(S), WorldWater.floorAt(S, C.x) - WorldWater.floorAt(S, P.x), P.y - WorldWater.floorAt(S, P.x)]
	said += "%s and %s, " % [String(P.state), String(C.state)]
	if ex == null:
		return said + ("on the way in, %d ticks left" % DirInterrupt.gi(P, DirInterrupt.APPR_LEFT) if DirBands.pending(P) else "no brawl")
	said += "in a brawl"
	if DirBrawl._g(P, DirBrawl.LINE) != 0:
		var b = DirStick._beat(ex, P)
		said += ", contact in %d, its reach %s bh" % [DirBrawl._g(P, DirBrawl.CONTACT) - DirBrawl._now(S), "%.2f" % float(b.args.get("stickReach", 0.0)) if b != null else "?"]
	return said + (", a last step under way" if P.rush != null else "")


func _chasedRows(all: bool) -> void:   # all: every tick of the sweep (--ci and --quick: a few of them)
	var one: Callable = func(x: Dictionary, k: int, why: String) -> bool: return (x.ends as Array).size() == 1 and int(x.ends[0][1]) == k and String(x.ends[0][2]) == why and not bool(x.left)
	for h in [["b", 38, 3.0, "B at the first stage", 1.0], ["b", 50, 6.0, "B at full", 1.0], ["stick", 36, 3.0, "the stick at stage 2", 1.0], ["stick", 50, 6.0, "the stick at stage 3", 4.0]]:
		var hand: String = h[0]
		var rel: int = h[1]
		var far: float = h[2]
		var tier: float = h[4]
		var stay: Dictionary = _chase(hand, rel, "", 0, 0.0, tier)
		for d in [1, 2]:
			var near: Dictionary = _chase(hand, rel, "apart", d, far - 0.6, tier)
			ok(float(stay.dmg) > 0.0 and String(near.why) == "apart" and absf(float(near.dmg) - float(stay.dmg)) < 0.05 and int(near.land) > rel + d and int(near.land) <= rel + d + 16 and one.call(near, 1, ""), "%s, let go, and %d tick(s) later they drift apart: it goes after him and lands %.1f at %d, what it does if he stays (%.1f) (%s)" % [h[3], d, float(near.dmg), int(near.land), float(stay.dmg), str(near.ends)])
		var past: Dictionary = _chase(hand, rel, "apart", 1, far + 0.6, tier)
		ok(String(past.why) == "apart" and float(past.dmg) == 0.0 and one.call(past, 4, "reach"), "... past %d body heights it meets nothing, and says reach (%s)" % [int(far), str(past.ends)])
		var last: int = int(stay.land) - rel   # (a blow that has landed is no longer on its way)
		for d in range(0, mini(4, last)):
			var fs: Dictionary = _chase(hand, rel, "strike", d, 0.0, tier)
			ok(float(fs.dmg) > 0.0 and float(fs.took) == 0.0 and one.call(fs, 1, ""), "... he starts a flight strike %d tick(s) after: it lands in his wind-up (%.1f at %d, the brawl ended '%s') and his strike never comes (%.1f taken) (%s)" % [d, float(fs.dmg), int(fs.land), String(fs.why), float(fs.took), str(fs.ends)])
		for way in ["dodge", "boost"]:
			for d in range(0, mini(5, last)):
				var lv: Dictionary = _chase(hand, rel, way, d, 0.0, tier)
				ok(String(lv.why) == "left" and float(lv.dmg) == 0.0 and one.call(lv, 4, "dodged") and int(lv.open) == int(DirBrawl.cfg().heavy.recoverWhiff), "... he leaves by a %s %d tick(s) after: it misses, dodged, and the player's open %d ticks (the brawl ended '%s'; %s)" % [way, d, int(lv.open), String(lv.why), str(lv.ends)])
		var bu: Dictionary = _chase(hand, rel, "burst", 1, 0.0, tier)
		ok(float(bu.dmg) == 0.0 and one.call(bu, 2, "his burst"), "... his burst beats it, by name (%s)" % str(bu.ends))
	# He paid to leave before it was let go: its reach is leftBh at either stage. Let go inside his dodge's protection, it's dodged; after it, and still in reach, it lands; past its reach, it says so.
	var lb: float = float(DirBrawl.cfg().chargeClose.leftBh)
	# A charge goes after a rival who left only with the grab charge on (grab_charge, off on main). On rising ground player one's then needs the last step too (charge_last_step), so these rows play with both.
	var stepWas: bool = _lastStep(true)
	print("      let go after he left: played with grabCharge on and chargeClose.lastStep on, set by the check (the data has them %s and %s)" % ["on" if DirInterrupt.grabChargeOn() else "off", "on" if stepWas else "off"])
	for h in [["b", 38, "B at the first stage", 1.0], ["b", 60, "B at full", 1.0], ["stick", 40, "the stick at stage 2", 1.0], ["stick", 60, "the stick at stage 3", 4.0]]:
		for way in ["dodge", "boost", "flat"]:
			var said: Array = []
			var bad: int = 0
			var wrong: Array = []   # [d, how it ended] of each let-go gone wrong
			for d in (range(1, 31) if all else [5, 10, 12, 16, 20, 30]):
				var b: Dictionary = _chase(h[0], h[1], way, -d, 0.0, h[3])
				if String(b.why) != "left" or (b.ends as Array).size() != 1:
					bad += 1
					said.append("%d: '%s' %s" % [d, String(b.why), str(b.ends)])
					continue
				var got: String = "lands" if int(b.ends[0][1]) == 1 and float(b.dmg) > 0.0 else String(b.ends[0][2])
				var since: int = (int(b.land) if got == "lands" else int(b.ends[0][0])) - (int(h[1]) - d)   # ticks from his leaving to its arrival
				var step: float = maxf(0.0, float(b.gap) - float(b.gapWas)) + 0.05   # (he's read as the tick begins, and moves in it: at the very line, a tick's flight either way)
				var right: bool = (got == "lands" and since >= SimAct.dodgeWindow and float(b.gap) <= lb) or (got == "dodged" and since < SimAct.dodgeWindow) or (got == "reach" and float(b.gap) + step > lb)
				if (d == 12 and way == "dodge" and got != "lands") or (d == 20 and got != "reach") or bool(b.left):
					right = false
				bad += 0 if right else 1
				if not right:
					wrong.append([d, "its wind-up ended %d ('%s') at %d; the miss cue: %s; %.1f damage" % [int(b.ends[0][1]), String(b.ends[0][2]), int(b.ends[0][0]), String(b.miss) if String(b.miss) != "" else "none", float(b.dmg)], int(b.ends[0][0])])
				said.append("%d: %.1f bh %s%s" % [d, float(b.gap), got if got != "" else ("fell short, " + String(b.miss) if String(b.miss) != "" else "NO WORD"), "" if right else " WRONG"])
			print("      %s let go 1 to 30 ticks after he left by a %s: %s" % [h[2], way, ", ".join(said)])
			ok(bad == 0, "%s, let go 1 to 30 ticks after he left by a %s: dodged inside his dodge, then it lands while he's within %.1f bh, then reach (%d wrong)" % [h[2], way, lb, bad])
			for w in wrong.slice(0, 3):   # (three at most: the same let-go again, tick by tick)
				print("      %s, let go %d ticks after a %s: %s" % [h[2], int(w[0]), way, String(w[1])])
				for line in _chase(h[0], h[1], way, -int(w[0]), 0.0, h[3], false, true).get("trace", []).slice(0, int(w[2]) - int(h[1]) + 2):
					print("        " + String(line))
		var fol: Dictionary = _chase(h[0], maxi(int(h[1]), 44), "dodge", -30, 0.0, h[3], true)
		ok(one.call(fol, 4, "reach") and float(fol.gap) > lb, "%s, let go 30 ticks after he left by a tap, the player flying after him all the way: reach (%.1f bh; %s)" % [h[2], float(fol.gap), str(fol.ends)])
	var flat: Array = _chase("b", 60, "flat", -40).gaps
	var tap: Array = _chase("b", 60, "dodge", -40).gaps
	var boost: Array = _chase("b", 60, "boost", -40).gaps
	for w in [["LT held as a pad sends it", flat], ["the boost alone", boost], ["a dodge tap", tap]]:
		print("      how far off he is 4, 8, 12, 16, 20, 30 and 40 ticks after he leaves, %s: %s bh" % [w[0], ", ".join([4, 8, 12, 16, 20, 30, 40].map(func(q): return "%.1f" % float(w[1][q]) if q < (w[1] as Array).size() else "-"))])
	ok(float(flat[SimAct.dodgeWindow]) > lb, "he leaves with LT held: past %.1f bh before his dodge runs out (%.1f at %d ticks)" % [lb, float(flat[SimAct.dodgeWindow]), SimAct.dodgeWindow])
	var drift: Dictionary = _chase("b", 50, "apart", 1, 5.0)
	ok(float(drift.dmg) > 0.0 and one.call(drift, 1, ""), "the same full B after the two of them drift apart still lands at 5 bh (%.1f)" % float(drift.dmg))
	# a tapped B, and a stick let go before stage 2: nothing moves
	for tp in [["b", 3, 2, "a tapped B"], ["stick", 20, 0, "the stick let go at stage 1"]]:
		var tapped: Dictionary = _chase(tp[0], tp[1], "dodge", tp[2])
		ok(float(tapped.dmg) == 0.0 and not (tapped.ends as Array).is_empty() and int(tapped.ends[0][1]) == 3 and String(tapped.ends[0][2]) == "brawl left", "%s, he leaves: lost with the brawl, as ever (%s)" % [tp[3], str(tapped.ends)])
	_lastStep(false)
	for way in ["dodge", "boost"]:
		var b: Dictionary = _chase("stick", 40, way, -12)
		var e: Array = b.ends[0] if (b.ends as Array).size() == 1 else [-1, -1, ""]
		ok(int(e[1]) == 4 and String(b.miss).begins_with("'reach'") and float(b.dmg) == 0.0 and float(b.gap) <= lb and int(e[0]) - 28 >= SimAct.dodgeWindow, "... the control, lastStep off: the stick at stage 2, let go 12 ticks after a %s, falls short of a rival it should reach (%.2f bh of %.1f, %d ticks after he left; ended %s; the miss: %s)" % [way, float(b.gap), lb, int(e[0]) - 28, str(b.ends), String(b.miss)])
	_lastStep(stepWas)
	var asMain: Dictionary = _chase("stick", 40, "dodge", -12, 0.0, 1.0, false, false, 0)
	print("      a figure, no row: the same let-go with grabCharge off, as on main: the brawl ended '%s', the wind-up %s, the miss '%s', %.1f damage" % [String(asMain.why), str(asMain.ends), String(asMain.miss), float(asMain.dmg)])


## Section 8: one charge held by `hand` to `rel` against the computer at `level`, its chance of an answer set to `chance`: "brawl" (in reach from the start), "planted" (from 8 bh), "carried" (in a brawl that ends at 30, 2.8 bh apart at the
## release), "beside" (in reach, the computer in its dodge as the press comes, so the hold plants there). Whether the charge was still his to let go, whether the blow hurt it, and what it did: [whole, hurt, slips, slips with no frames, what it noted of him on that hand].
func _seen(seed: int, hand: String, where: String, level: String, chance: float, rel: int, other: Array = []) -> Array:
	DirInterrupt.setGrabChargeForce(1)
	var S: SimState = _stage(seed, 8.0 if where == "planted" else 0.0, true, level)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var bl: Dictionary = DirAI.lv().brawl
	var was = bl.holdAnswer
	bl["holdAnswer"] = chance
	var ho: Dictionary = DirAI.skill().grabCharge.holdOther
	var hoWas = ho[level]
	if not other.is_empty():
		ho[level] = other   # (the answers that aren't a grab: [slip, give ground, guard])
	var r := {"whole": false}
	_play(S, rel + 50, func(t, S2, r2):
		var i := SimIntent.new()
		var toC: float = SimMathx.jsign(SimWrap.sdx(P.x, C.x))
		if where == "beside" and t < 14:
			C.act.dodgeTick = S2.tick
		if hand == "b":
			i.sig = t == 0
			i.sigHeld = t < rel
		else:
			i.rsStart = t == 0
			i.rsHeld = t < rel
			i.rsRelease = t == rel
			i.rsDir = SimStrikeRead.RIGHT if toC >= 0.0 else SimStrikeRead.LEFT
			i.rsLevel = 3 if t >= 46 else (2 if t >= 28 else (1 if t >= 12 else 0))
		if where == "carried" and t == 30 and DirBrawl.exOf(S2) != null and DirBrawl.isBrawl(DirBrawl.exOf(S2)):
			DirBrawl.end(S2, DirBrawl.exOf(S2), "apart")
		if where == "carried" and t == rel - 1:
			C.x = SimWrap.wrap(P.x + toC * (float(DirData.contact().offset) + 2.8 * DirInterrupt.BH))
		if t == rel - 1:
			r2["whole"] = DirBrawl.inPlace(P) or (DirBrawl.exOf(S2) != null and (not DirBrawl.winding(S2, P).is_empty() or DirStick.holding(P)))
			if hand == "stick" and DirBeamMove.stage(P) < 2:
				r2["whole"] = false   # (Combat, 2026-12-20: the computer never answers a stick hold below stage 2, by design; a burst of its can hold the hold's clock back, so a try still at stage 1 at the release isn't one it could answer)
		return [i, null], r)
	var hurt: float = 0.0
	var slips: int = 0
	var bare: int = 0
	for e in r.ev:
		if String(e[1]) == "damage" and int(e[5]) == 0 and int(e[6]) == 1 and String(e[2]) != "impact" and String(e[2]) != "guard" and int(e[0]) >= rel:
			hurt += float(e[7])
		elif String(e[1]) == "cue" and String(e[2]) == "hold_dodge" and int(e[4]) == 1:
			slips += 1
			bare += 1 if String(e[3]) == "slip_no_frames" else 0
	var noted: int = DirBrawl._seeG(P, DirBrawl.SEE_STICK) if hand == "stick" else DirBrawl._hvG(P, 0)
	bl["holdAnswer"] = was
	ho[level] = hoWas
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return [bool(r.whole), hurt > 0.0, slips, bare, noted]


func _seenRows(tries: int) -> void:
	for c in [["b", "planted", 50], ["stick", "planted", 50], ["b", "carried", 50], ["stick", "carried", 50], ["b", "beside", 50], ["stick", "beside", 50], ["stick", "brawl", 34]]:
		for chance in [1.0, 0.0]:
			var whole: int = 0
			var hurt: int = 0
			var slips: int = 0
			var bare: int = 0
			for sd in range(1, tries + 1):
				var x: Array = _seen(sd, c[0], c[1], "medium", chance, c[2], [1.0, 0.0, 0.0])   # (the slip itself: every answer that isn't a grab a slip)
				if not bool(x[0]):
					continue   # it took the charge from him first, in its own play
				whole += 1
				hurt += 1 if bool(x[1]) and int(x[3]) == 0 else 0
				slips += 1 if int(x[2]) > 0 else 0
				bare += int(x[3])
			if chance == 1.0:
				ok(whole * 4 >= tries and hurt == 0 and slips > 0, "Medium, always answering, every answer but a grab a slip: %s let go %s, %d of %d tries still his to let go: it meets nothing (%d hurt it, %d slips, %d past the slip's own rule)" % [c[0], c[1], whole, tries, hurt, slips, bare])
			else:
				ok(whole * 4 >= tries and slips == 0 and hurt > 0, "... never answering: no slip (%d), and it hurts in %d of %d" % [slips, hurt, whole])
	# the data's own mix at Medium (ai.json grabCharge.holdOther.medium, [0.67, 0.33, 0]: Game Design's ruling of the 20%): always answering,
	# a slip still meets nothing, and about a third of the answers step back instead
	var mixW: int = 0
	var mixSlip: int = 0
	var mixSlipHurt: int = 0
	var mixBack: int = 0
	for c in [["b", "planted", 50], ["b", "beside", 50], ["stick", "planted", 50]]:
		for sd in range(1, tries + 1):
			var x: Array = _seen(sd, c[0], c[1], "medium", 1.0, c[2])
			if not bool(x[0]):
				continue
			mixW += 1
			if int(x[2]) > 0:
				mixSlip += 1
				mixSlipHurt += 1 if bool(x[1]) and int(x[3]) == 0 else 0
			else:
				mixBack += 1
	ok(mixW > 0 and mixSlip > 0 and mixSlipHurt == 0 and mixBack > 0, "Medium, always answering, with the data's mix (%s): of %d charges still his to let go, %d slipped and none of those hurt it (%d); %d were answered another way (stepping back or a grab)" % [str(DirAI.skill().grabCharge.holdOther.medium), mixW, mixSlip, mixSlipHurt, mixBack])
	var early: int = 0
	for sd in range(1, tries + 1):
		var y: Array = _seen(sd, "stick", "brawl", "medium", 1.0, 20)
		early += 1 if int(y[2]) > 0 or int(y[4]) != 0 else 0
	ok(early == 0, "the stick let go before stage 2 is never slipped or counted (%d of %d)" % [early, tries])
	var easy: int = 0
	for sd in range(1, tries + 1):
		for h in ["b", "stick"]:
			var z: Array = _seen(sd, h, "planted", "easy", 1.0, 50)
			easy += 1 if int(z[2]) > 0 or (h == "stick" and int(z[4]) != 0) else 0
	ok(easy == 0, "Easy is as it was: a charge planted at range is never answered (%d of %d)" % [easy, 2 * tries])
	# the hands counted apart
	DirInterrupt.setGrabChargeForce(1)
	var S: SimState = _stage(11, 0.0, true, "medium")
	var P = S.fighters[0]
	var by: Dictionary = {"windowTicks": 300, "byCount": [0.1, 0.2, 0.3]}
	var hc: Dictionary = DirAI.skill().grabCharge.holdCount
	var hcWas = hc.medium
	hc["medium"] = "window"   # (this row reads the window's count; the count since a blow has its own rows, _countRows)
	var got: Array = [DirBrawl._seeShare(P, false, 100, by), DirBrawl._seeShare(P, true, 150, by), DirBrawl._seeShare(P, true, 200, by), DirBrawl._seeShare(P, false, 250, by), DirBrawl._seeShare(P, true, 250, by), DirBrawl._seeShare(P, true, 700, by)]
	hc["medium"] = hcWas
	ok(str(got) == str([0.1, 0.1, 0.2, 0.2, 0.3, 0.1]) and DirBrawl._seeSame(P, true, 709) == 700 and DirBrawl._seeSame(P, true, 730) == 730, "each hand's holds are counted apart, and one hold read on two clocks is one hold (%s)" % str(got))
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	DirAI.level = ""


## Section 7: a press beside a rival who's doing `foe` ("dodging", "running", "standing", "buried"), by `hand` ("stick", "b", "x", "y"), let go at `rel`; open: an opening of that many ticks from the push. When an exchange of his own began
## and what it was ("" a brawl's), when he planted, and what it all came to.
func _beside(seed: int, gcOn: int, hand: String, foe: String, rel: int, open: int = 0) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(seed, 0.2, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var r := {"ex": -1, "tpl": "", "brawl": -1, "plant": -1}
	if foe == "buried":
		C.state = "down"
		C.embedT = WorldContact.K_EMB_TICKS - 34   # 34 ticks into his burial: the free blow's window is 40
		C.y = WorldTerrain.groundY(S, C.x, C.z)
		P.y = C.y
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	if foe == "dodging" or foe == "running":
		for _k in range(2):   # he's dodging or running already when the press comes (begun on the press's own tick, which the game read first was the seed's: a plain brawl on 2 seeds of 5)
			var j0 := SimIntent.new()
			if foe == "running":
				j0.sprint = true
				j0.mx = SimMathx.jsign(SimWrap.sdx(P.x, C.x))
			else:
				C.act.dodgeTick = S.tick
			SimCore.step(S, [SimIntent.new(), j0])
	if open > 0:
		DirInterrupt._open(S, P, DirInterrupt.OPEN_PLAIN, open)
	_play(S, 110, func(t, S2, r2):
		var toC: float = SimMathx.jsign(SimWrap.sdx(P.x, C.x))
		var ex = S2.dirS.ex
		if ex != null and t > 0:
			if DirBrawl.isBrawl(ex):
				if int(r2.brawl) < 0:
					r2["brawl"] = t - 1
			elif int(r2.ex) < 0 and ex.A == P:
				r2["ex"] = t - 1
				r2["tpl"] = String(ex.tpl)
		if int(r2.plant) < 0 and DirBrawl.inPlace(P):
			r2["plant"] = t - 1
		var i := SimIntent.new()
		var j := SimIntent.new()
		match hand:
			"stick":
				i.rsStart = t == 0
				i.rsHeld = t < rel
				i.rsRelease = t == rel
				i.rsDir = SimStrikeRead.RIGHT if toC >= 0.0 else SimStrikeRead.LEFT
				i.rsLevel = 3 if t >= 46 else (2 if t >= 28 else (1 if t >= 12 else 0))
			"b":
				i.sig = t == 0
				i.sigHeld = t < rel
			"x":
				i.light = t == 0
				i.lightHeld = t < rel
			"y":
				i.heavy = t == 0
				i.heavyHeld = t < rel
		if foe == "running":
			j.sprint = true
			j.mx = toC
		elif foe == "dodging" and t < 40:
			C.act.dodgeTick = S2.tick   # in his dodge, again and again
		return [i, j], r)
	r["dmg"] = 0.0
	r["land"] = -1
	r["ends"] = []
	for e in r.ev:
		if String(e[1]) == "damage" and int(e[5]) == 0 and int(e[6]) == 1 and String(e[2]) != "impact" and int(r.land) < 0:
			r["land"] = int(e[0])
			r["dmg"] = float(e[7])
		elif String(e[1]) == "cue" and String(e[2]) == "windup" and String(e[3]) == "end" and int(e[4]) == 0:
			(r.ends as Array).append([int(e[0]), int(e[12]), String(e[10])])
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


func _besideRows(tries: int) -> void:
	var line: Dictionary = {"stick": SimInputData.ti(["strike", "dwell"], 12), "b": int(DirBands.data().lunge.windupTicks.heavy)}
	for hand in ["stick", "b"]:
		for foe in ["dodging", "running", "standing"]:
			var held: int = 0
			var planned: int = 0
			var off: int = 0
			var one: Dictionary = {}
			for sd in range(1, tries + 1):
				var x: Dictionary = _beside(sd, 1, hand, foe, 60)
				held += 1 if int(x.plant) >= 0 or int(x.brawl) >= 0 else 0
				planned += 1 if int(x.ex) >= 0 else 0
				one = x
				if sd <= 5:
					off += 1 if int(_beside(sd, 0, hand, foe, 60).ex) >= 0 else 0
			ok(held == tries and planned == 0 and (foe == "standing" or (off == 5 and int(one.plant) == int(line[hand]))), "%s held beside a rival who's %s, %d tries: %d charge and %d planned exchanges start (it plants at %d, or goes on in a brawl at %d; with the switch off %d of 5 were planned)" % [hand, foe, tries, held, planned, int(one.plant), int(one.brawl), off])
		for foe in ["dodging", "running"]:
			for rel in ([3, 6, 10] if hand == "stick" else [4, 8]):
				var y: Dictionary = _beside(11, 1, hand, foe, rel)
				var z: Dictionary = _beside(11, 0, hand, foe, rel)
				ok(int(y.ex) == rel and int(y.plant) < 0 and String(y.tpl) != "" and int(z.ex) >= 0, "%s let go at %d beside a rival who's %s: the exchange starts on that tick (%d, '%s'; at %d with the switch off)" % [hand, rel, foe, int(y.ex), String(y.tpl), int(z.ex)])
		# the charge let go: its own blow
		var go: Dictionary = _beside(11, 1, hand, "dodging", 60)
		ok(int(go.ex) < 0 and int(go.land) > 60 and float(go.dmg) > 0.0 and (go.ends as Array).size() <= 1, "%s held to 60, his dodging over by then: it's the charge's own blow (%.1f at %d, %s)" % [hand, float(go.dmg), int(go.land), str(go.ends)])
		# openings count from the push
		var rel2: int = 9
		var rip: Dictionary = _beside(11, 1, hand, "standing", rel2, 6)
		var now: Dictionary = _beside(11, 0, hand, "standing", rel2, 6)
		ok(int(rip.ex) == rel2 and String(rip.tpl) == String(now.tpl) and int(now.ex) >= 0, "%s, an opening of 6 ticks, flicked and let go at %d: it's the same exchange as one started on the push (%s at %d, %s at %d)" % [hand, rel2, String(rip.tpl), int(rip.ex), String(now.tpl), int(now.ex)])
		var pass_: Dictionary = _beside(11, 1, hand, "standing", 60, 6)
		ok(int(pass_.ex) < 0 and int(pass_.plant) == int(line[hand]), "... held, it lets the opening pass and charges (planted at %d)" % int(pass_.plant))
		var bur: Dictionary = _beside(11, 1, hand, "buried", rel2)
		var burOff: Dictionary = _beside(11, 0, hand, "buried", rel2)
		ok(String(bur.tpl) == DirBury.TPL and String(burOff.tpl) == DirBury.TPL and int(bur.ex) == rel2 and float(bur.dmg) > 0.0, "%s flicked at a buried rival 34 ticks into his burial and let go at %d, past the window's 40: still the free blow (%s at %d, %.1f; with the switch off %.1f)" % [hand, rel2, String(bur.tpl), int(bur.ex), float(bur.dmg), float(burOff.dmg)])
	_returnerRows()
	_pushClockRows()
	for hand in ["x", "y"]:
		for foe in ["dodging", "running"]:
			var n1: Dictionary = _beside(11, 1, hand, foe, 60)
			var n0: Dictionary = _beside(11, 0, hand, foe, 60)
			ok(int(n1.ex) == int(n0.ex) and int(n1.ex) >= 0 and String(n1.tpl) == String(n0.tpl) and int(n1.plant) < 0, "%s held beside a rival who's %s: nothing moves (%s at %d, %s at %d)" % [hand.to_upper(), foe, String(n1.tpl), int(n1.ex), String(n0.tpl), int(n0.ex)])


## Section 7's other ways in (Game Design, rulings-2026-12-13.md section 7, 15 December; QA's joint read on 77bd10806): the player's intent for `hand`
## ("stick" or "b") on tick t: pressed on 0 and held to `rel`; or, with `again`, let go at 4 and pressed again at `again`, held from there.
func _kDrive(hand: String, t: int, rel: int, toC: float, again: int = -1) -> SimIntent:
	var i := SimIntent.new()
	var down: bool = (t < rel) if again < 0 else (t < 4 or t >= again)
	var start: bool = t == 0 or t == again
	var from: int = again if again >= 0 and t >= again else 0
	match hand:
		"stick":
			i.rsStart = start
			i.rsHeld = down
			i.rsRelease = t == (rel if again < 0 else 4)
			i.rsDir = SimStrikeRead.RIGHT if toC >= 0.0 else SimStrikeRead.LEFT
			i.rsLevel = 0 if not down else (3 if t - from >= 46 else (2 if t - from >= 28 else (1 if t - from >= 12 else 0)))
		"b":
			i.sig = start
			i.sigHeld = down
	return i


## His taunt answered: the rival (no brain) taunts from 30 bh `pre` ticks before the press. When the meeting started (challenge_answered), when he
## planted, and what the taunt paid.
func _answer(seed: int, gcOn: int, hand: String, rel: int, pre: int = 0) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(seed, 30.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	DirBands.farPress(S, C, P, SimAct.LIGHT, 0, S.tick)
	for _k in range(pre):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	var r := {"meet": -1, "plant": -1, "pays": "", "taunt0": DirBands.taunting(C)}
	S.out.fx.clear()
	S.out.feed.clear()
	_play(S, 100, func(t, S2, r2):
		if int(r2.plant) < 0 and DirBrawl.inPlace(P):
			r2["plant"] = t - 1
		return [_kDrive(hand, t, rel, SimMathx.jsign(SimWrap.sdx(P.x, C.x))), SimIntent.new()], r)
	for e in r.ev:
		if String(e[1]) == "cue" and String(e[2]) == "challenge_answered" and int(r.meet) < 0:
			r["meet"] = int(e[0])
		elif String(e[1]) == "cue" and String(e[2]).begins_with("taunt_credit_") and String(r.pays) == "":
			r["pays"] = String(e[2]).substr(13)
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## A flight in from 30 bh at a rival who's down (he sent him: a far press follows him, DirFollow). When his exchange started and what it was, when he
## began to wait at the arrival, and when he planted.
func _flyIn(seed: int, gcOn: int, hand: String, rel: int, again: int = -1) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	DirFollow.setForce(1)
	var S: SimState = _stage(seed, 30.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	C.state = "down"
	C.stateT = -1.5   # (down for 2.25 s)
	C.y = WorldTerrain.groundY(S, C.x, C.z)
	DirFollow.sent(S, P)
	var r := {"ex": -1, "tpl": "", "plant": -1, "held": -1, "flies": false}
	_play(S, 150, func(t, S2, r2):
		var ex = S2.dirS.ex
		if ex != null and int(r2.ex) < 0 and ex.A == P:
			r2["ex"] = t - 1
			r2["tpl"] = String(ex.tpl)
		if int(r2.plant) < 0 and DirBrawl.inPlace(P):
			r2["plant"] = t - 1
		if int(r2.held) < 0 and DirBands.pending(P) and (DirInterrupt.gi(P, DirInterrupt.APPR_REQ) & DirBands.HOLD) != 0:
			r2["held"] = t - 1
		return [_kDrive(hand, t, rel, SimMathx.jsign(SimWrap.sdx(P.x, C.x)), again), SimIntent.new()], r)
	for fd in r.feed:
		if String(fd[1]).contains(": FLIES IN"):
			r["flies"] = true
	SimCore.dispose(S)
	DirFollow.setForce(-1)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## A press 4 bh out that lunges, with the rival dodging (no brawl) and coming in beside him during the crouch: when an exchange of his started, and
## when he planted.
func _crouch(seed: int, gcOn: int, hand: String, rel: int) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(seed, 4.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var r := {"ex": -1, "tpl": "", "plant": -1, "lunge": false}
	C.act.dodgeTick = S.tick
	_play(S, 90, func(t, S2, r2):
		var ex = S2.dirS.ex
		if ex != null and int(r2.ex) < 0 and ex.A == P:
			r2["ex"] = t - 1
			r2["tpl"] = String(ex.tpl)
		if int(r2.plant) < 0 and DirBrawl.inPlace(P):
			r2["plant"] = t - 1
		if t < 40:
			C.act.dodgeTick = S2.tick   # in his dodge, again and again (as _beside's)
		var toC: float = SimMathx.jsign(SimWrap.sdx(P.x, C.x))
		if t == 3:
			C.x = SimWrap.wrap(P.x + toC * (float(DirData.contact().offset) + 0.3 * DirInterrupt.BH))   # he comes in beside him during the crouch
		return [_kDrive(hand, t, rel, toC), SimIntent.new()], r)
	for fd in r.feed:
		if String(fd[1]).contains(": LUNGE"):
			r["lunge"] = true
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## The stick's charge let go and on its way in by a snap that misses him (DirBands._snapMissed): [missed, the wind-up's ends as [how, why]].
func _snapMiss(gcOn: int, commit: bool) -> Array:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 20.0, false)
	var P = S.fighters[0]
	DirInterrupt.si(P, DirInterrupt.APPR_REQ, SimAct.LIGHT | DirBands.SNAP | (DirBands.COMMIT if commit else 0))
	DirInterrupt.si(P, DirInterrupt.APPR_TICK, S.tick - 20)
	DirBrawl._gcS(P, DirBrawl.GC_IPK, 2 | DirBrawl.GC_BGO | ((S.tick - 4) << 9))   # let go 5 ticks ago
	S.out.fx.clear()
	var missed: bool = DirBands._snapMissed(S, P, DirInterrupt.gi(P, DirInterrupt.APPR_REQ))
	var ends: Array = []
	for e in _evs(S):
		if String(e[0]) == "cue" and String(e[1]) == "windup" and String(e[2]) == "end":
			ends.append([int(e[11]), String(e[9])])
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return [missed, ends]


func _kindsRows() -> void:
	var line: Dictionary = {"stick": SimInputData.ti(["strike", "dwell"], 12), "b": int(DirBands.data().lunge.windupTicks.heavy)}
	for hand in ["stick", "b"]:
		var a6: Dictionary = _answer(11, 1, hand, 6)
		var aHold: Dictionary = _answer(11, 1, hand, 60)
		var aOff: Dictionary = _answer(11, 0, hand, 60)
		var aLate: Dictionary = _answer(11, 1, hand, 8, 40)
		ok(bool(a6.taunt0) and int(a6.meet) == 6 and String(a6.pays) == "full" and int(a6.plant) < 0, "%s answering his taunt, let go at 6: the meeting starts on that tick (%d), and his taunt pays in full (%s)" % [hand, int(a6.meet), String(a6.pays)])
		ok(int(aHold.meet) < 0 and int(aHold.plant) == int(line[hand]) and String(aHold.pays) != "full" and String(aHold.pays) != "" and int(aOff.meet) == 0, "... held past the line: no meeting, he charges where he stands (planted at %d), and the taunt pays as ignored (%s); with the switch off the meeting starts on the push (%d)" % [int(aHold.plant), String(aHold.pays), int(aOff.meet)])
		ok(int(aLate.meet) == 8 and String(aLate.pays) == "full", "... pushed 40 ticks into his taunt of 45 and let go at 8, after it would have ended: still answered (the meeting at %d, it pays %s)" % [int(aLate.meet), String(aLate.pays)])
		var fOff: Dictionary = _flyIn(11, 0, hand, 140)
		var fMid: Dictionary = _flyIn(11, 1, hand, 8)
		var arr: int = int(fMid.ex)
		var fIn: Dictionary = _flyIn(11, 1, hand, arr + 6)
		var fHold: Dictionary = _flyIn(11, 1, hand, 140)
		var fNew: Dictionary = _flyIn(11, 1, hand, 0, 20)
		ok(bool(fMid.flies) and arr > 8 and arr == int(fOff.ex) and int(fMid.plant) < 0 and int(fMid.held) < 0, "%s flown in from 30 bh at a rival who's down, let go mid-flight: the exchange starts on arrival (%d, '%s'; with the switch off, held throughout, at %d)" % [hand, arr, String(fMid.tpl), int(fOff.ex)])
		ok(int(fIn.ex) == arr + 6 and int(fIn.held) == arr and int(fIn.plant) < 0, "... let go 6 ticks after arriving, inside the line: it waited from the arrival (%d), and the exchange starts as he lets go (%d)" % [int(fIn.held), int(fIn.ex)])
		ok((int(fHold.ex) < 0 or int(fHold.ex) > int(fHold.plant)) and int(fHold.held) == arr and int(fHold.plant) == arr + int(line[hand]), "... held through the arrival: no exchange; he charges beside him %d ticks after arriving, not after the push (planted at %d, arrived at %d; his first exchange %d: the charge's own blow, later)" % [int(line[hand]), int(fHold.plant), arr, int(fHold.ex)])
		ok(int(fNew.ex) == arr and int(fNew.held) < 0, "... let go at 4 and pressed again at 20, held: that's another press, and the exchange starts on arrival (%d)" % int(fNew.ex))
		var cHold: Dictionary = _crouch(11, 1, hand, 60)
		var cOff: Dictionary = _crouch(11, 0, hand, 60)
		ok(bool(cHold.lunge) and (int(cHold.ex) < 0 or int(cHold.ex) > int(cHold.plant)) and int(cHold.plant) >= 0 and int(cHold.plant) <= int(line[hand]) + 1 and int(cOff.ex) >= 0 and String(cOff.tpl) != "" and String(cOff.tpl) != "brawl", "%s pushed 4 bh out, lunging, the dodging rival beside him before the crouch ends: held, no planned exchange, he plants at %d (with the switch off: '%s' at %d)" % [hand, int(cHold.plant), String(cOff.tpl), int(cOff.ex)])
		if hand == "stick":
			var cRel: Dictionary = _crouch(11, 1, hand, 9)
			ok(int(cRel.ex) == 9 and int(cRel.plant) < 0, "... let go at 9, inside the line: the exchange starts on that tick (%d)" % int(cRel.ex))
	for commit in [false, true]:
		var sm: Array = _snapMiss(1, commit)
		var so: Array = _snapMiss(0, commit)
		ok(bool(sm[0]) and (sm[1] as Array).size() == 1 and int(sm[1][0][0]) == 4 and String(sm[1][0][1]) == ("dodged" if commit else "reach") and (so[1] as Array).is_empty(), "the stick's charge let go, its snap missing him (%s): it met nothing, said once as '%s', never 'on the way' (%s; the switch off: %s)" % ["he slipped it" if commit else "out of its reach", "dodged" if commit else "reach", str(sm[1]), str(so[1])])


## The stick's "still held" on one clock (QA's charge gate on c66d2c3ab: 7 fly-ins and a taunt answer spent): a push held through a hit-stop
## (sim ticks pass, the live clock doesn't) is still the same push; a push let go and pushed again isn't. The rival (no brain) 20 bh off, so the
## push flies in; the freeze is staged by moving the sim's tick alone, as a hit-stop does.
func _pushClockRows() -> void:
	DirInterrupt.setGrabChargeForce(1)
	var S: SimState = _stage(11, 20.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var to: float = SimMathx.jsign(SimWrap.sdx(P.x, C.x))
	for t in range(4):
		SimCore.step(S, [_kDrive("stick", t, 200, to), SimIntent.new()])
	var pt: int = DirInterrupt.gi(P, DirInterrupt.APPR_TICK)
	var w: int = DirInterrupt.gi(P, DirInterrupt.APPR_REQ) & 3
	var h0: int = DirBrawl.pressHeld(S, P, pt, w)
	S.tick += 8   # a hit-stop's eight ticks: the sim's count moves, the live clock (S.T) doesn't
	var h1: int = DirBrawl.pressHeld(S, P, pt, w)
	var tk: int = DirBrawl._gcG(P, DirBrawl.GC_PTK)
	DirBrawl._gcS(P, DirBrawl.GC_PTK, 0)   # the old reading, by the clocks alone (the negative control)
	var h2: int = DirBrawl.pressHeld(S, P, pt, w)
	DirBrawl._gcS(P, DirBrawl.GC_PTK, tk)
	S.tick -= 8
	ok(pt > 0 and h0 == 2 and h1 == 2 and h2 == 0, "a stick push flying in, held through a hit-stop's 8 ticks: still the same press (%d, then %d); by the clocks alone it read as let go (%d)" % [h0, h1, h2])
	var r := SimIntent.new()
	r.rsRelease = true
	r.rsDir = SimStrikeRead.RIGHT if to >= 0.0 else SimStrikeRead.LEFT
	SimCore.step(S, [r, SimIntent.new()])
	SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	for t in range(3):
		SimCore.step(S, [_kDrive("stick", t, 200, to), SimIntent.new()])
	var h3: int = DirBrawl.pressHeld(S, P, pt, w)
	ok(h3 == 0, "... let go and pushed again: the first press isn't held (%d)" % h3)
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)


## Section 7's third kind (Game Design, rulings-2026-12-13.md section 7, "A third kind", 17 December): the rival (no brain) flying back to the
## player from a send, `out` ticks from arriving, past his crouch, as the player pushes `hand` and holds it to `rel`. When the meeting's cue
## (return_met) came, when he planted, and when the rival's own exchange started ("none": nothing pressed, the control).
func _returner(seed: int, gcOn: int, hand: String, out: int, rel: int) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(seed, 20.0, false)
	var P = S.fighters[0]
	var C = S.fighters[1]
	DirBrawl._s(C, DirBrawl.RET_N, 1)
	DirBrawl._s(C, DirBrawl.RET_AT, DirBrawl._now(S))
	DirBands.begin(S, C, P, SimAct.LIGHT, 0, S.tick)   # his approach back (bands.return): its crouch, then the flight
	var r := {"met": -1, "plant": -1, "cex": -1, "tell": false, "claim": false, "reached": false}
	for _k in range(200):
		if DirInterrupt.gi(C, DirInterrupt.APPR_WIND) == 0 and DirInterrupt.gi(C, DirInterrupt.APPR_LEFT) <= out:
			r["reached"] = DirInterrupt.gi(C, DirInterrupt.APPR_LEFT) == out
			break
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	S.out.fx.clear()
	S.out.feed.clear()
	_play(S, 90, func(t, S2, r2):
		var ex = S2.dirS.ex
		if ex != null and int(r2.cex) < 0 and ex.A == C:
			r2["cex"] = t - 1
		if int(r2.plant) < 0 and DirBrawl.inPlace(P):
			r2["plant"] = t - 1
		if t == 1:
			r2["claim"] = DirBands.pending(P) and (DirInterrupt.gi(P, DirInterrupt.APPR_REQ) & DirBands.HOLD_RET) != 0
		return [_kDrive(hand, t, rel, SimMathx.jsign(SimWrap.sdx(P.x, C.x))), SimIntent.new()], r)
	for e in r.ev:
		if String(e[1]) == "cue" and String(e[2]) == "return_met" and int(r.met) < 0:
			r["met"] = int(e[0])
		elif String(e[1]) == "cue" and String(e[2]) == "windup" and String(e[3]) == "return":
			r["tell"] = true
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


func _returnerRows() -> void:
	var line: Dictionary = {"stick": SimInputData.ti(["strike", "dwell"], 12), "b": int(DirBands.data().lunge.windupTicks.heavy)}
	for hand in ["stick", "b"]:
		var a: Dictionary = _returner(11, 1, hand, 30, 6)
		ok(bool(a.reached) and bool(a.claim) and int(a.met) == 6 and int(a.plant) < 0 and (int(a.cex) < 0 or int(a.cex) > int(a.met)), "%s pushed with him 30 ticks out on his way back and let go at 6: the push claims the meeting (%s), and they meet on the tick it's let go (the cue at %d, not the push's), his own blow never first (%d)" % [hand, str(a.claim), int(a.met), int(a.cex)])
		var b: Dictionary = _returner(11, 1, hand, 9, 11)
		var bw: bool = hand == "stick"   # (B's line is 10: let go at 11 is past it, a charge; the stick's is 12)
		if bw:
			ok(bool(b.reached) and int(b.met) == 11 and (int(b.cex) < 0 or int(b.cex) > 11), "... 9 ticks out and let go at 11: he lands, waits, and they meet beside him as it's let go (the cue at %d); his first blow didn't start before it (%d)" % [int(b.met), int(b.cex)])
		var b2: Dictionary = _returner(11, 1, hand, 9, 9)
		ok(bool(b2.reached) and int(b2.met) == 9 and (int(b2.cex) < 0 or int(b2.cex) > 9), "... 9 ticks out and let go at 9, as he lands: they meet beside him on that tick (%d), his first blow not before (%d)" % [int(b2.met), int(b2.cex)])
		var c: Dictionary = _returner(11, 1, hand, 30, 80)
		var none: Dictionary = _returner(11, 1, "none", 30, 0)   # the control: nothing pressed
		ok(bool(c.reached) and int(c.met) < 0 and int(c.plant) == int(line[hand]) and int(c.cex) >= 0 and int(c.cex) == int(none.cex), "... 30 ticks out and held past the line: he charges where he stands (planted at %d), there's no meeting and no cue, and the rival comes in as if nothing were pressed: his own exchange at %d, as with no press at all (%d)" % [int(c.plant), int(c.cex), int(none.cex)])
		var d: Dictionary = _returner(11, 1, hand, 7, 80)
		ok(bool(d.reached) and not bool(d.claim) and int(d.met) < 0, "... a push 7 ticks out, under meetMinTicks: no claim and no meeting; the press waits, as before (claim %s, cue %d)" % [str(d.claim), int(d.met)])
		var o: Dictionary = _returner(11, 0, hand, 30, 80)
		ok(int(o.met) == 0 and not bool(o.claim), "... with the switch off, held, they meet on the push as before (the cue at %d)" % int(o.met))


## The hold count (Game Design, rulings-2026-12-13.md section 8, 15 December): at Medium (ai.json grabCharge.holdCount "since") a hold counts the
## holds on its hand since the player's last blow that wasn't a charge and touched, however far apart; Easy keeps its window.
func _countRows() -> void:
	DirInterrupt.setGrabChargeForce(1)
	var by: Dictionary = {"windowTicks": 300, "byCount": [0.1, 0.2, 0.3]}
	var S: SimState = _stage(11, 0.0, true, "medium")
	var P = S.fighters[0]
	var since: bool = DirBrawl.holdCountSince()
	var a: Array = [DirBrawl._seeShare(P, false, 1000, by), DirBrawl._seeShare(P, false, 1600, by), DirBrawl._seeShare(P, false, 2200, by)]
	ok(since and str(a) == str([0.1, 0.2, 0.3]), "Medium counts holds since his last other blow: three B holds 10 s apart, nothing between, are the first, second and third (%s; the window would read each alone)" % str(a))
	DirBrawl._seeS(P, DirBrawl.SEE_TOUCH, 2300 + 1)   # a blow of his touched at 2300
	var b: Array = [DirBrawl._seeShare(P, true, 2400, by), DirBrawl._seeShare(P, false, 2500, by), DirBrawl._seeShare(P, false, 2600, by)]
	ok(str(b) == str([0.1, 0.1, 0.2]), "... a blow that touched at 2300 starts it again: the stick's hold at 2400 is its own hand's first, and B's at 2500 and 2600 the first and second (%s)" % str(b))
	SimCore.dispose(S)
	var S2: SimState = _stage(11, 0.0, true, "easy")
	var P2 = S2.fighters[0]
	var e: Array = [DirBrawl._seeShare(P2, false, 1000, by), DirBrawl._seeShare(P2, false, 1600, by), DirBrawl._seeShare(P2, false, 1700, by)]
	ok(not DirBrawl.holdCountSince() and str(e) == str([0.1, 0.1, 0.2]), "Easy keeps its window: B holds at 1000, 1600 and 1700 read as the first, the first and the second (%s)" % str(e))
	SimCore.dispose(S2)
	DirAI.level = ""
	var lt: Array = _touchBy("light", 1)
	var bt: Array = _touchBy("charge", 1)
	var lo: Array = _touchBy("light", 0)
	ok(int(lt[0]) > 0 and bool(lt[1]), "a light of his that lands in a brawl starts the count again (noted at live tick %d)" % (int(lt[0]) - 1))
	ok(int(bt[0]) == 0 and bool(bt[1]), "... a full B charge's blow that lands doesn't (noted: %d)" % int(bt[0]))
	ok(int(lo[0]) == 0 and bool(lo[1]), "... and with the switch off nothing is written (%d)" % int(lo[0]))
	# The stick's own chances (Game Design, rulings-2026-12-13.md section 8's end, 17 December): Medium's data, the same count, stick 0/15/30, B 0/30/60
	DirInterrupt.setGrabChargeForce(1)   # (the rows above end on the data's switch; the level's chances below are grabCharge's set)
	var S3: SimState = _stage(11, 0.0, true, "medium")
	var P3 = S3.fighters[0]
	var ha = DirAI.lv().brawl.holdAnswer
	var st: Array = [DirBrawl._seeShare(P3, true, 1000, ha), DirBrawl._seeShare(P3, true, 1600, ha), DirBrawl._seeShare(P3, true, 2200, ha)]
	var bt2: Array = [DirBrawl._seeShare(P3, false, 1000, ha), DirBrawl._seeShare(P3, false, 1600, ha), DirBrawl._seeShare(P3, false, 2200, ha)]
	ok(DirBrawl.holdCountSince() and str(st) == str([0.0, 0.15, 0.3]) and str(bt2) == str([0.0, 0.3, 0.6]), "Medium's data: three stick holds, nothing between, are answered at %s; three B holds on the same count at %s (stick 0/15/30, B 0/30/60)" % [str(st), str(bt2)])
	SimCore.dispose(S3)
	DirAI.level = ""
	DirInterrupt.setGrabChargeForce(-1)


## The player's blow in reach of a rival with no brain: a light tapped on tick 0, or B held to 60 (full) and let go. [the count's touch slot after, a
## blow of his landed]
func _touchBy(how: String, gcOn: int) -> Array:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 0.2, false)
	var P = S.fighters[0]
	var r := {}
	_play(S, 120, func(t, S2, r2):
		var i := SimIntent.new()
		if how == "light":
			i.light = t == 0
			i.lightHeld = t < 3
		else:
			i.sig = t == 0
			i.sigHeld = t < 60
		return [i, SimIntent.new()], r)
	var landed: bool = false
	for e in r.ev:
		if String(e[1]) == "damage" and int(e[5]) == 0 and int(e[6]) == 1 and float(e[7]) > 0.0:
			landed = true
	var noted: int = DirBrawl._seeG(P, DirBrawl.SEE_TOUCH)
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return [noted, landed]


## The stick's hold in reach, his energy enough for its first stage only (so it is full there), and the rival's medium at `mAt`.
func _stickFull(gcOn: int, mAt: int) -> Dictionary:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(11, 0.0, false)
	var P = S.fighters[0]
	var r := {}
	_play(S, 120, func(t, S2, r2):
		var i := SimIntent.new()
		i.rsStart = t == 0
		i.rsHeld = t < 44
		i.rsDir = 2
		i.rsRelease = t == 44
		i.rsLevel = 3 if t >= 40 else (2 if t >= 25 else (1 if t >= 12 else 0))
		if t < mAt and DirStick._g(P, DirStick.ST_ON) == 2:
			P.ki = 1.5   # charging: stage 1 he can pay (price 1), stage 2 he can't (2): full at stage 1
		if t == mAt - 1:
			r2["fullAt"] = DirBeamMove.fullNow(P)
			r2["stage"] = DirBeamMove.stage(P)
			r2["ki"] = P.ki
		var j := SimIntent.new()
		j.heavy = t == mAt
		return [i, j], r)
	r["pLand"] = -1
	r["lost"] = false
	for e in r.ev:
		if e[1] == "damage" and e[5] == 0 and e[6] == 1 and int(r.pLand) < 0 and e[0] > mAt:
			r.pLand = e[0]
		elif e[1] == "cue" and e[2] == "stick_refused" and e[4] == 0:
			r.lost = true
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return r


## ---------------------------------------------------------------- the computer
## Three holds in a row against the computer (B held 40 ticks, a visible hold let go charging before full; the next when he is free and the
## rival is in the close band again). Returns [grabbed (a clinch or a throw on him), its grabs, slips, guards, give-grounds, twice running].
func _threeHolds(seed: int, level: String, gcOn: int) -> Array:
	DirInterrupt.setGrabChargeForce(gcOn)
	var S: SimState = _stage(seed, 0.0, true, level)
	var P = S.fighters[0]
	var C = S.fighters[1]
	var grabbed: bool = false
	var catches: int = 0
	var slips: int = 0
	var guards: int = 0
	var gives: int = 0
	var pressN: int = 0
	var pressAt: int = -1
	var grabbedHolds: Array = []
	var guardSeen: Dictionary = {}
	var giveSeen: Dictionary = {}
	for t in range(2400):
		var i := SimIntent.new()
		if pressN < 3 and (pressAt < 0 or t >= pressAt + 45) and P.stunTicks <= 0 and P.state != "launched" and P.state != "down" and DirBrawl._g(P, DirBrawl.LINE) == 0 and not DirGrapple.holds(P) and DirBands.band(P, C) == DirBands.CLOSE:
			pressAt = t
			pressN += 1
			i.sig = true
			i.sigHeld = true
		elif pressN >= 3 and t > pressAt + 240:
			break
		elif pressAt >= 0 and t < pressAt + 40:
			i.sigHeld = true
		SimCore.step(S, [i, null])
		if DirBrawl._windOn(P) and DirBrawl._g(P, DirBrawl.HOLD_AT) > 0:
			var oh: int = DirBrawl._g(P, DirBrawl.HOLD_AT)
			if C.input != null and C.input.guard and not guardSeen.has(oh):
				guardSeen[oh] = true
				guards += 1
			if DirBrawl._g(C, DirBrawl.AI_GIVE) == 1 and not giveSeen.has(oh):
				giveSeen[oh] = true
				gives += 1
		for e in _evs(S):
			if e[0] == "cue" and e[1] == "grapple_catch" and e[2] == "tell" and e[3] == 1:
				catches += 1
				grabbedHolds.append(pressN)
			elif e[0] == "cue" and ((e[1] == "grapple_clinch" and e[2] == "start") or (e[1] == "grapple_catch" and e[2] == "throw")):
				grabbed = true
			elif e[0] == "cue" and e[1] == "hold_dodge" and e[3] == 1:
				slips += 1
	var twice: bool = false
	for k in range(1, grabbedHolds.size()):
		if int(grabbedHolds[k]) == int(grabbedHolds[k - 1]) + 1:
			twice = true
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return [grabbed, catches, slips, guards, gives, twice]


## Computer against computer, the switch on: every catch's tell, the gap at it, and each fighter's ticks since his last.
func _scan(seed: int, level: String) -> Array:
	DirInterrupt.setGrabChargeForce(1)
	DirAI.level = level
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": true, "p2": true}, {"horde": false, "intro": false})
	var reach: float = float(DirBrawl.cfg().give.get("lightReachBh", 0.6))
	var tells: int = 0
	var outN: int = 0
	var worst: float = -9.0
	var closest: int = 1 << 20
	var last: Array = [-1, -1]
	for t in range(mticks):
		SimCore.step(S, [null, null])
		for e in S.out.fx:
			if e.type == "cue" and String(e.kind) == "grapple_catch" and String(e.text) == "tell":
				var a: int = int(e.actor)
				var g: float = (DirBands.dist(S.fighters[a], S.fighters[1 - a]) - float(DirData.contact().offset)) / DirInterrupt.BH
				tells += 1
				worst = maxf(worst, g)
				if g > reach + 0.05:
					outN += 1
				if last[a] >= 0:
					closest = mini(closest, S.tick - int(last[a]))
				last[a] = S.tick
		S.out.fx.clear()
		S.out.feed.clear()
		if S.game.ko != null:
			break
	SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	return [tells, outN, worst, closest]


func _init() -> void:
	# The old opening (window 9b): World's opening band (planet.json touchClear 2400, touchReach 3100) moves where the fight starts, and its
	# reaches, charges, grapples and the computer's holds were measured at the fixed places of the old one,
	# so this check runs on the opening it was written on, as parity's rows do (touchClear 0, the planets made so far forgotten). This process only.
	WorldPin.oldOpening()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--matches="):
			matches = int(a.substr(10))
		elif a.begins_with("--ticks="):
			mticks = int(a.substr(8))
		elif a == "--trial":
			trial = true
		elif a == "--quick":
			quick = true
		elif a == "--old-place":
			oldPlace = true
		elif a == "--ci":
			g7Tries = 20
			g7Off = false
	DirInterrupt.setGrabChargeForce(0)
	var gc: Dictionary = DirInterrupt.data().get("grabCharge", {})
	var aigc: Dictionary = DirAI.skill().get("grabCharge", {})
	var miss1: Array = DirInterrupt.applySet(DirInterrupt.data().duplicate(true), gc.get("set", {}))
	var miss2: Array = DirInterrupt.applySet(DirAI.skill().duplicate(true), aigc.get("set", {}))
	var off0: Array = [DirGrapple.cfg().clinch.max, DirGrapple.cfg().lockout, DirGrapple.cfg().noRegrab, DirBands.data().lunge.speed]
	DirInterrupt.setGrabChargeForce(1)
	var on1: Array = [DirGrapple.cfg().clinch.max, DirGrapple.cfg().lockout, DirGrapple.cfg().noRegrab, DirBands.data().lunge.speed, DirGrapple.cfg().throw.get("holdBreak", {}).is_empty()]
	DirInterrupt.setGrabChargeForce(-1)
	ok(bool(gc.get("enabled", true)) == trial, "the switch is %s (interrupts.json grabCharge.enabled)" % ("on in Orb's state" if trial else "off on main"))
	ok(miss1.is_empty() and miss2.is_empty() and gc.get("set", {}).size() > 0 and aigc.get("set", {}).size() > 0, "every dotted path of both set blocks names a value that exists (missed: %s %s)" % [str(miss1), str(miss2)])
	ok(int(on1[0]) == int(gc.set["grapple.clinch.max"]) and int(on1[1]) == int(gc.set["grapple.lockout"]) and int(on1[2]) == int(gc.set["grapple.noRegrab"]) and float(on1[3]) == float(gc.set["bands.lunge.speed"]) and bool(on1[4]) and int(off0[0]) != int(on1[0]), "on, the merge replaces them (clinch %s, lockout %s, noRegrab %s, lunge %s, hold-break bonus gone %s); off, the file's (%s)" % [str(on1[0]), str(on1[1]), str(on1[2]), str(on1[3]), str(on1[4]), str(off0)])
	print("  switches that may answer an A: " + _rowsNow(["pad_answers", "lone_pad", "dash_through", "walls"]))
	var caughtOld: bool = _place("where the match starts", true)
	var caughtOpen: bool = _place("open ground", false)
	print("  the first A outside a brawl begins a catch: where the match starts %s, on open ground %s (moved %s, after %d columns); the rows below stand %s" % [str(caughtOld), str(caughtOpen), str(opens[11].moved), int(opens[11].tried), "where the match starts" if oldPlace else "on open ground"])
	ok(not bool(opens[11].none), "the stage: open ground was found (else these rows saw nothing they were made for)")
	# --- G1
	var bOut: Dictionary = _reach(1.5, true, 1)
	var bOutOff: Dictionary = _reach(1.5, true, 0)
	var bIn: Dictionary = _reach(0.3, true, 1)
	ok(int(bIn.tellAt) >= 0, "G1: in a brawl a player's A in reach (0.3 bh) is the catch's tell")
	ok(int(bOut.tellAt) < 0 and int(bOut.missAt) >= 0 and int(bOut.missN) == -1 and int(bOut.open) >= int(DirGrapple.cfg().catch.whiffOpen) - 1 and int(bOut.lock) <= 0, "... out of reach (1.5 bh) it is a miss at the press: no tell, open %d ticks (catch.whiffOpen %d), no lockout (%d)" % [int(bOut.open), int(DirGrapple.cfg().catch.whiffOpen), int(bOut.lock)])
	ok(int(bOutOff.tellAt) >= 0, "... with the switch off the same A starts a tell")
	var cOut: Dictionary = _reach(2.0, false, 1)
	var cOutOff: Dictionary = _reach(2.0, false, 0)
	ok(int(cOut.tellAt) < 0 and int(cOut.missAt) >= 0 and int(cOutOff.tellAt) >= 0, "... in the close band (2 bh) out of reach: a miss at the press, the grab never flies in (with the switch off it flies in)")
	var mid: Dictionary = _reach(6.0, false, 1)
	var midOff: Dictionary = _reach(6.0, false, 0)
	ok(int(mid.missAt) < 0 and int(mid.tellAt) < 0 and str(mid.far) == str(midOff.far), "... in the middle band A is still the taunt: no miss, no tell, the same as with the switch off")
	# --- G2
	var ref: Dictionary = _charge(60, "none", [], 1)
	var held: Dictionary = _charge(64, "A", [46], 1)
	var inTell: Dictionary = _charge(60, "A", [56], 1)
	var early: Dictionary = _charge(60, "A", [24], 1)
	var heldOff: Dictionary = _charge(64, "A", [46], 0)
	_cline("the full charge alone", ref)
	_cline("a catch landing on it, held full", held)
	_cline("let go in the tell", inTell)
	_cline("a catch before full", early)
	_cline("held full, the switch off", heldOff)
	ok(not bool(held.clinch) and int(held.miss) >= 0 and int(held.missN) == -2 and int(held.landed) >= 0 and absf(float(held.dmg) - float(ref.dmg)) < 0.01, "G2: a full charge is grab-proof: the catch lands as a miss, the charge lands later at its plain worth (%.1f against %.1f: no counter-hit)" % [float(held.dmg), float(ref.dmg)])
	ok(not bool(inTell.clinch) and bool(inTell.stopped) and int(inTell.landed) >= 0, "... let go in the tell, its blow stops the grab as any landing blow does")
	ok(bool(early.clinch) and int(early.landed) < 0, "... before full the grab still ties him up and stops the wind-up")
	ok(bool(heldOff.clinch) and int(heldOff.landed) < 0, "... with the switch off the catch ties up a full charge (the rule as it was)")
	# --- C3: the heavy charge (the staged charges: their own rows)
	var lt: Dictionary = _charge(66, "light", [50], 1)
	var fl: Dictionary = _charge(66, "light", [50, 54], 1)
	var md: Dictionary = _charge(66, "medium", [40], 1)
	var hv: Dictionary = _charge(66, "heavy", [20], 1)
	ok(int(lt.landed) >= 0 and int(fl.landed) >= 0 and int(md.landed) >= 0 and int(hv.landed) < 0 and int(hv.full) >= 0, "C3: once full only a heavy stops the fist charge: after a light, two quick lights and a medium it lands; a heavy on it stops it")
	# --- G3, G5, G6 and the moments
	var down: Dictionary = _moment(1, true, [20, 40], [], 3)
	var up: Dictionary = _moment(1, true, [20, 40], [], 1)
	var across: Dictionary = _moment(1, true, [20, 40], [], 2)
	print("      the throws (switch on): down %s at %d, up %s at %d, across %s at %d (the clinch began at %d)" % [down.endText, int(down.endAt), up.endText, int(up.endAt), across.endText, int(across.endAt), int(down.clinchStart)])
	ok(int(down.clinchStart) >= 0 and down.endText == "thrown_down" and up.endText == "thrown_up" and across.endText == "throw_across", "moments 1, 3, 4: catch, clinch, throw; a catch on a guard is one ahead, and from there the throws go by the stick (down, up, across)")
	var shape: Dictionary = _moment(1, false, [], [], 0)
	var clMax: int = int(DirInterrupt.data().grabCharge.set["grapple.clinch.max"])
	ok(int(shape.clinchStart) >= 0 and int(shape.endAt) >= 0 and int(shape.endAt) - int(shape.clinchStart) <= clMax + 2, "G3: with nobody pummelling the clinch ends by %d ticks (%d: %s)" % [clMax, int(shape.endAt) - int(shape.clinchStart), shape.endText])
	var blows: Dictionary = _moment(1, false, [], [], 0, {"lightInTell": 5})
	ok(bool(blows.stopped) and int(blows.clinchStart) < 0, "moment 2: blows beat grabs: a light landing in the tell stops it")
	var rev: Dictionary = _moment(1, true, [20, 40], [40], 0)
	ok(rev.endText == "reversal" and int(rev.get("endActor", -1)) == 1, "moment 5: the reversal: two behind, a sharp pummel on the pulse throws instead (%s by %d)" % [rev.endText, int(rev.get("endActor", -1))])
	var tech: Dictionary = _moment(1, false, [], [], 0, {"techAt": 2})
	ok(tech.endText == "tech", "moment 6: the tech: the caught fighter's A just after the landing parts them (%s); the perfect catch isn't built" % tech.endText)
	var stray: Dictionary = _moment(1, false, [20], [], 0, {"strayAt": 6})
	ok(bool(stray.stray) and int(stray.voids) >= 1 and int(stray.steps) == 0, "moment 7: a stray voids the next pummel (stray %s, void %d, steps %d)" % [str(stray.stray), int(stray.voids), int(stray.steps)])
	var lock: Dictionary = _moment(1, false, [], [], 0, {"again": 100})
	ok(lock.refused == "lockout", "moment 9 and G5: an A inside the lockout after an attempt is refused (%s)" % lock.refused)
	var picks: Array = []
	for on in [0, 1]:
		DirInterrupt.setGrabChargeForce(on)
		var S: SimState = _stage(7, 0.0, false)
		var row: Array = []
		for slot in [0, 1]:
			for k in range(12):
				row.append(DirGrapple._aiThrowQ(S, S.fighters[slot], S.fighters[1 - slot], k))
		picks.append(row)
		SimCore.dispose(S)
	DirInterrupt.setGrabChargeForce(-1)
	ok(picks[0] == picks[1], "moment 8: the computer's throw picks, by each fighter's personality, are the same with the switch on as off")
	# --- C3, the staged holds: the stick's hold full at the last stage he can pay for
	var sOn: Dictionary = _stickFull(1, 18)
	var sOff: Dictionary = _stickFull(0, 18)
	print("      the stick's hold, at stage %s (full %s, ki %.1f), a medium at 18: switch on lands %d (lost %s); off lands %d (lost %s)" % [str(sOn.get("stage", -1)), str(sOn.get("fullAt", false)), float(sOn.get("ki", -1.0)), int(sOn.pLand), str(sOn.lost), int(sOff.pLand), str(sOff.lost)])
	ok(bool(sOn.get("fullAt", false)) and int(sOn.pLand) >= 0 and not bool(sOn.lost) and int(sOff.pLand) < 0, "C3: a stick hold full at the last stage he can pay for shrugs off a medium before tick 28 and lands; with the switch off the medium stops it")
	# --- C4
	DirInterrupt.setGrabChargeForce(1)
	var rSweet: float = DirBrawl._reachOf({"charged": true, "charge": 1.0, "sweet": true}, DirBrawl.BIG)
	var rLate: float = DirBrawl._reachOf({"charged": true, "charge": 1.0}, DirBrawl.BIG)
	DirInterrupt.setGrabChargeForce(-1)
	var onTime: Dictionary = _charge(47, "none", [], 1)
	var late: Dictionary = _charge(64, "none", [], 1)
	var ft: bool = false
	var fl2: bool = false
	for fd in onTime.feed:
		ft = ft or String(fd[1]).contains("ON TIME")
	for fd in late.feed:
		fl2 = fl2 or String(fd[1]).contains("ON TIME")
	ok(absf(rSweet - rLate - float(DirInterrupt.data().grabCharge.charge.sweetReachBh)) < 0.001 and ft and not fl2, "C4: let go within %d ticks of full it reaches %.1f bh (late: %.1f); a release 3 ticks after full is on time, 20 after isn't" % [int(DirInterrupt.data().grabCharge.charge.sweetTicks), rSweet, rLate])
	# --- 2b, the charge at range
	var ipc: Dictionary = DirInterrupt.data().grabCharge.charge.inPlace
	var tap: Dictionary = _range(8.0, 1, 3, -1)
	var hold: Dictionary = _range(8.0, 1, 60, -1)
	var holdOff: Dictionary = _range(8.0, 0, 60, -1)
	var early2: Dictionary = _range(8.0, 1, 30, -1)
	_rline("tap B at 8 bh", tap)
	_rline("hold B at 8 bh to 60", hold)
	_rline("hold B at 8 bh, the switch off", holdOff)
	_rline("hold B at 8 bh, let go at 30", early2)
	ok(int(tap.pLunge) >= 0 and not String(tap.fs).contains("CHARGES IN PLACE"), "R1: a tap at range lunges as before")
	ok(String(hold.fs).contains("CHARGES IN PLACE") and (int(hold.cBrawl) < 0 or int(hold.cBrawl) >= 60) and absf(float(hold.get("move", 1.0)) - float(ipc.moveMul)) < 0.001 and int(hold.pFull) >= 0, "... held past the crouch he charges in place (no lunge: no brawl before he lets go), at %.1f of his speed, and reaches full (at %d)" % [float(hold.get("move", 1.0)), int(hold.pFull)])
	ok(int(hold.pFly) >= 60 and int(hold.pFlyN) >= 1 and int(hold.pFlyN) <= int(ipc.fullFlight.maxTicks) and int(hold.pLand) > int(hold.pFly), "R4: let go full it flies to him in %d ticks (at most %d) and lands (at %d)" % [int(hold.pFlyN), int(ipc.fullFlight.maxTicks), int(hold.pLand)])
	var sweetR: Dictionary = _range(8.0, 1, 47, -1)
	print("      damage from 8 bh: full (let go at 60) %.1f, on time (at 47) %.1f, a tap %.1f; a full charge in reach %.1f" % [float(hold.get("pDmg", 0.0)), float(sweetR.get("pDmg", 0.0)), float(tap.get("pDmg", 0.0)), float(ref.dmg)])
	ok(float(hold.get("pDmg", 0.0)) >= 0.97 * float(ref.dmg) and float(hold.get("pDmg", 0.0)) <= 1.05 * float(ref.dmg) and float(tap.get("pDmg", 0.0)) < float(hold.get("pDmg", 0.0)) and float(sweetR.get("pDmg", 0.0)) >= float(hold.get("pDmg", 0.0)) - 0.01, "R4 by damage: a full charge flown in from range lands the full charge's worth (%.1f; in reach %.1f), a tap less (%.1f), a release on time no less (%.1f)" % [float(hold.get("pDmg", 0.0)), float(ref.dmg), float(tap.get("pDmg", 0.0)), float(sweetR.get("pDmg", 0.0))])
	var medW: float = float(DirBrawl.cfg().medium.worth) * DirBrawl._unit()
	ok(int(early2.pLunge2) >= 30 and int(early2.pLunge2Wind) == 0 and float(early2.get("pDmg", 0.0)) > 1.5 * medW, "R5: let go before full it lunges (at %d), with no second crouch (crouch %d), and lands as a tapped heavy (%.1f; a medium is %.1f)" % [int(early2.pLunge2), int(early2.pLunge2Wind), float(early2.get("pDmg", 0.0)), medW])
	ok(int(holdOff.pLunge) >= 0 and int(holdOff.pLunge) < 20, "... with the switch off the held B lunges at once, as today")
	var midR: Dictionary = _range(8.0, 1, 60, 14)
	var closeR: Dictionary = _range(2.0, 1, 60, 14)
	_rline("8 bh, a reacted heavy at 14", midR)
	print("        its feed: " + String(midR.fs).substr(0, 900))
	_rline("2 bh, a reacted heavy at 14", closeR)
	ok(int(midR.pFull) >= 0 and (int(midR.cLand) < 0 or int(midR.cLand) > int(midR.pFull)), "2b: from the mid band a charge reaches full (%d) before a reacted heavy lands (%d)" % [int(midR.pFull), int(midR.cLand)])
	ok(int(closeR.pFull) < 0 and int(closeR.cLand) >= 0, "... from 2 bh it doesn't: the reacted heavy lands first (%d)" % int(closeR.cLand))
	for sp in [["hit", "y", 50], ["hit", "b", 50], ["dodge", "y", 50], ["dodge", "b", 50], ["hit", "y", 38], ["dodge", "y", 38]]:   # (short of full the mark made a Y a tapped B; a tapped B is one already)
		var rel: int = sp[2]
		var after: Dictionary = _spent(true, sp[0], sp[1], rel)
		var plain: Dictionary = _spent(false, sp[0], sp[1], rel)
		ok(int(after.cut) > rel and int(after.began) > rel + 10 and int(after.began) <= rel + 40 and float(plain.dmg) > 0.0 and absf(float(after.dmg) - float(plain.dmg)) < 0.05, "a B let go %s and stopped on its way in (%s, at %d) is spent: the %s he taps next, landing inside 40 ticks of the release (its brawl at %d), does its own %.1f and no more (%.1f)" % ["full" if rel == 50 else "short of full", "a hit" if sp[0] == "hit" else "his own dodge", int(after.cut), String(sp[1]).to_upper(), int(after.began), float(plain.dmg), float(after.dmg)])
	var r7: Dictionary = _range(8.0, 1, -1, 0)
	var r7off: Dictionary = _range(8.0, 0, -1, 0)
	_rline("the rival's heavy from 8 bh", r7)
	_rline("... the switch off", r7off)
	ok(int(r7.cBrawl) >= 0 and int(r7.cLand) - int(r7.cBrawl) >= 28 and int(r7off.cLand) >= 0 and int(r7.cLand) > int(r7off.cLand), "R7: a heavy pressed from the mid band winds up as it arrives: it lands %d ticks after arriving (%d with the switch off: its wind-up ran on the way)" % [int(r7.cLand) - int(r7.cBrawl), int(r7off.cLand) - int(r7off.cBrawl)])
	var dodged: Dictionary = _range(8.0, 1, 60, -1, 25)
	ok(String(dodged.fs).contains("DROPS THE CHARGE") and int(dodged.pLand) < 0, "R3: a dodge tap drops the charge in place for nothing")
	# --- (c) and the hand-in's price
	var more: float = float(DirBrawl.cfg().heavy.charge.ki) - float(DirBrawl.cfg().heavy.ki)
	var e38: Dictionary = _range(8.0, 1, 38, -1)
	var back: float = float(e38.kis[39]) - float(e38.kis[38])
	var keep: float = float(hold.kis[61]) - float(hold.kis[60])
	print("      let go at 38 (between the first flash and full): energy %.2f -> %.2f (+%.2f, the first flash's price %.2f); let go full at 60: %+.2f" % [float(e38.kis[38]), float(e38.kis[39]), back, more, keep])
	ok(absf(back - more) < 0.5 and absf(keep) < 0.5, "(c): let go from range between the first flash and full, it goes as a tapped heavy and the first flash's price comes back (+%.1f); let go full, nothing comes back" % back)
	var sk4: Dictionary = _stickRange(8.0, 4)
	var sk9: Dictionary = _stickRange(8.0, 9)
	var sk30: Dictionary = _stickRange(8.0, 30)
	for pr in [["a flick of 4", sk4], ["let go at 9", sk9], ["held to 30", sk30]]:
		var q: Dictionary = pr[1]
		print("      the stick at 8 bh, %s: moves at %d, speed share at 9 %.2f, plants at %d (%s), in place %s" % [pr[0], int(q.get("moved", -1)), float(q.get("move9", -1.0)), int(q.plantAt), q.plantText, str(q.inPlace)])
	ok(int(sk4.get("moved", -1)) >= 0 and int(sk4.get("moved", -1)) <= 9 and not bool(sk4.inPlace) and int(sk4.plantAt) < 0, "2d: a stick flick of 4 ticks lunges at the crouch's end, as before (moves at %d)" % int(sk4.get("moved", -1)))
	ok(not bool(sk9.inPlace) and int(sk9.plantAt) < 0 and absf(float(sk9.get("move9", 0.0)) - 1.0) < 0.001 and int(sk9.get("moved", -1)) >= 9 and int(sk9.get("moved", -1)) > int(sk4.get("moved", -1)), "... one let go at 9, under its 12-tick dwell, holds the crouch (no half speed, no plant, no cue) and lunges on the release (moves at %d)" % int(sk9.get("moved", -1)))
	ok(bool(sk30.inPlace) and sk30.plantText == "stick" and int(sk30.plantAt) >= 11 and int(sk30.plantAt) <= 13, "... one held past its dwell plants at 12 (charge_plant stick at %d) and charges in place" % int(sk30.plantAt))
	ok(hold.plantText == "b" and int(hold.plantAt) >= 9 and int(hold.plantAt) <= 11, "B plants at the crouch's end, 10 (charge_plant b at %d)" % int(hold.plantAt))
	var midLate: Dictionary = _range(8.0, 1, 60, 18)   # (the heavy a little later, so it opens the brawl past the first flash in Orb's state too: at 14 it came at 31 there)
	ok(int(midLate.chgCues) == 1 and int(midLate.cBrawl) >= 32 and int(midLate.cBrawl) < 60, "a charge in place paid at the first flash and handed into a brawl (at %d) pays and flashes once (%d)" % [int(midLate.cBrawl), int(midLate.chgCues)])
	# --- C5
	var mm: float = float(ipc.moveMul)
	var oWalk: Dictionary = _outlive(1, "walk", 30, 60, 5.5)
	var oFar: Dictionary = _outlive(1, "walk", 30, 60, 8.0)
	var oWalkOff: Dictionary = _outlive(0, "walk", 30, 60, 5.5)
	var oLeft: Dictionary = _outlive(1, "left", 30, 70)
	var oSelf: Dictionary = _outlive(1, "self", 30, 60)
	var oX: Dictionary = _outlive(1, "x", 25, 70)
	var oXoff: Dictionary = _outlive(0, "x", 25, 70)
	var oY: Dictionary = _outlive(1, "y", 25, 70)
	var oB: Dictionary = _outlive(1, "b", 25, 70)
	_oline("walked apart to 5.5 bh at 30, let go at 60", oWalk)
	_oline("... to 8 bh", oFar)
	_oline("... to 5.5 bh, the switch off", oWalkOff)
	_oline("the rival boosts away at 30", oLeft)
	_oline("he boosts away himself at 30", oSelf)
	_oline("the rival's flight strike X at 25, let go at 70", oX)
	_oline("... the switch off", oXoff)
	_oline("the rival's flight strike Y at 25", oY)
	_oline("the rival's flight strike B at 25", oB)
	print("        X's feed: " + String(oX.fs).substr(0, 900))
	ok(bool(oWalk.carried) and bool(oWalk.ip) and absf(float(oWalk.move) - mm) < 0.001 and int(oWalk.landAt) >= 60 and absf(float(oWalk.landDmg) - float(ref.dmg)) < 0.5 and not bool(oWalkOff.carried) and int(oWalkOff.landAt) < 0, "C5: walked apart past breakBh, the charge goes on (in place, at %.1f of his speed); let go full at 5.5 bh it closes in and lands (at %d) at the full charge's worth (%.1f); with the switch off the brawl's end clears it" % [float(oWalk.move), int(oWalk.landAt), float(oWalk.landDmg)])
	ok(bool(oFar.carried) and bool(oFar.meets) and int(oFar.landAt) < 0, "... let go full past chargeClose's reach (8 bh) it meets nothing")
	ok(bool(oLeft.carried) and not bool(oSelf.carried) and int(oSelf.landAt) < 0, "... the rival's boost-away doesn't end it; his own does")
	ok(bool(oX.carried) and bool(oX.holds) and int(oX.landAt) >= 0 and int(oXoff.landAt) < 0, "C5 and E45: the rival's flight strike from the brawl doesn't end it, and its X (a light) does its damage through the armour: the charge lands (at %d); with the switch off the brawl's end clears it" % int(oX.landAt))
	ok(bool(oY.holds) and int(oY.landAt) >= 0 and int(oY.cHit) >= int(DirBrawl.cfg().heavy.armour.mediumUntilTicks), "... its Y landing past tick %d (a medium; at %d) goes through too" % [int(DirBrawl.cfg().heavy.armour.mediumUntilTicks), int(oY.cHit)])
	ok(bool(oB.carried) and not bool(oB.holds) and int(oB.landAt) < 0, "... its B (a heavy) stops it")
	# --- C5 for the right stick, and the beam's hold (rulings-2026-12-13.md section 1)
	var kRef: Dictionary = _keepStick(1, "apart", 1000, 60)   # (never ended: the same hold let go in its brawl)
	var kLeft: Dictionary = _keepStick(1, "left", 30, 60)
	var kLeftOff: Dictionary = _keepStick(0, "left", 30, 60)
	var kEarly: Dictionary = _keepStick(1, "left", 6, 60)
	var kNear: Dictionary = _keepStick(1, "apart", 30, 60, "near")
	var kFar: Dictionary = _keepStick(1, "apart", 30, 60, "far")
	var kLight: Dictionary = _keepStick(1, "apart", 30, 60, "light")
	var kLightOff: Dictionary = _keepStick(0, "apart", 30, 60, "light")
	var kMed: Dictionary = _keepStick(1, "apart", 2, 60, "medium")
	var kMedLate: Dictionary = _keepStick(1, "apart", 20, 60, "medium")
	var kHeavy: Dictionary = _keepStick(1, "apart", 20, 80, "heavy")
	var kGrab: Dictionary = _keepStick(1, "apart", 2, 60, "grab")
	var kX: Dictionary = _keepStick(1, "x", 30, 60)
	var kXOff: Dictionary = _keepStick(0, "x", 30, 60)
	var kSelf: Dictionary = _keepStick(1, "self", 30, 60)
	var kDodge: Dictionary = _keepStick(1, "apart", 30, 60, "dodge")
	var kGuard: Dictionary = _keepStick(1, "apart", 30, 60, "guard")
	for kl in [["the hold let go in its brawl", kRef], ["the rival boosts away at 30", kLeft], ["... the switch off", kLeftOff], ["... at 6, still winding", kEarly], ["apart, then 2.5 bh", kNear], ["apart, then 3.5 bh", kFar], ["apart, then his light", kLight], ["... the switch off", kLightOff], ["apart at 2, then his medium", kMed], ["apart at 20, then his medium", kMedLate], ["apart at 20, then his heavy", kHeavy], ["apart at 2, then his grab", kGrab], ["the rival's flight strike X", kX], ["... the switch off", kXOff], ["his own boost-away", kSelf], ["apart, then his own dodge", kDodge], ["apart, then his own guard", kGuard]]:
		_kline(String(kl[0]), kl[1])
	ok(bool(kLeft.carried) and bool(kLeft.ip) and absf(float(kLeft.move) - mm) < 0.001 and int(kLeft.landAt) >= 60 and absf(float(kLeft.landDmg) - float(kRef.landDmg)) < 0.05 and float(kRef.landDmg) > 0.0 and not bool(kLeftOff.carried) and int(kLeftOff.landAt) < 0, "C5, the right stick: the rival boosts away and the charge goes on in place at %.1f of his speed; let go it closes in and lands (at %d) for what the same hold does in a brawl (%.1f); with the switch off the brawl's end clears it" % [mm, int(kLeft.landAt), float(kRef.landDmg)])
	ok(bool(kEarly.carried) and str(kEarly.stages) == str(kRef.stages) and not (kRef.stages as Array).is_empty() and int(kEarly.starts) == 1 and absf(float(kEarly.landDmg) - float(kRef.landDmg)) < 0.05, "... one still winding goes on too, on the same clock: its stages come on the ticks they do in a brawl (%s), and it's said to start once" % str(kEarly.stages))
	ok(int(kNear.landAt) >= 60 and bool(kFar.meets) and int(kFar.landAt) < 0, "... let go at stage 2 it reaches 2.5 bh (at %d) and not 3.5: chargeClose's firstBh, as in a brawl" % int(kNear.landAt))
	ok(int(kLight.tookAt) > 30 and float(kLight.took) < float(kLightOff.took) and int(kLight.landAt) >= 60 and absf(float(kLight.landDmg) - float(kRef.landDmg)) < 0.05 and int(kLightOff.landAt) < 0, "... a brawl started again takes it back with its armour: a light does %.1f of %.1f and the charge lands (at %d); with the switch off there's nothing to land" % [float(kLight.took), float(kLightOff.took), int(kLight.landAt)])
	ok(int(kMed.tookAt) > 0 and int(kMed.tookAt) < int(DirStick.cfg().armour.mediumUntilTicks) and int(kMed.landAt) < 0 and int(kMedLate.tookAt) >= int(DirStick.cfg().armour.mediumUntilTicks) and int(kMedLate.landAt) >= 60, "... a medium landing before tick %d stops it (at %d), and one after doesn't (at %d)" % [int(DirStick.cfg().armour.mediumUntilTicks), int(kMed.tookAt), int(kMedLate.tookAt)])
	ok(int(kHeavy.tookAt) > 0 and int(kHeavy.landAt) < 0 and bool(kGrab.clinch) and int(kGrab.landAt) < 0, "... a heavy stops it, and a grab before it's full")
	ok(bool(kX.carried) and bool(kX.counters) and int(kX.tookAt) < 0 and not bool(kXOff.counters) and int(kXOff.tookAt) > 0, "... the rival's flight strike from the brawl doesn't end it: it meets him, as a stick strike held anywhere does; with the switch off he's hit")
	ok(not bool(kSelf.carried) and int(kSelf.landAt) < 0 and bool(kDodge.drops) and int(kDodge.landAt) < 0 and bool(kGuard.drops) and int(kGuard.landAt) < 0, "... his own boost-away, dodge or guard still drops it")
	for pa in [20, 34, 50]:   # in each of its stages
		var pl: Dictionary = _planted(pa)
		var clock: bool = (pl.stages as Array).size() == (kRef.stages as Array).size()   # the same stages on the same live ticks: his light's hit-stop, if it lands first, holds the clock a tick or two
		for q in range((pl.stages as Array).size() if clock else 0):
			var behindBy: int = int(pl.stages[q][0]) - int(kRef.stages[q][0])
			clock = clock and String(pl.stages[q][1]) == String(kRef.stages[q][1]) and behindBy >= 0 and behindBy <= (3 if int(pl.stages[q][0]) > pa else 0)
		ok(bool(pl.ip) and int(pl.began) >= pa and (pl.told as Array).is_empty() and clock and int(pl.landAt) >= 60 and absf(float(pl.landDmg) - float(kRef.landDmg)) < 0.05, "... one planted at range, never in a brawl, is taken in by the rival's (begun at %d): its stages come when they do there (%s), it's told nothing (%s), and it lands what it does there (%.1f at %d)" % [int(pl.began), str(pl.stages), str(pl.told), float(pl.landDmg), int(pl.landAt)])
	var none: bool = true
	for kr in [kLeft, kLeftOff, kEarly, kNear, kFar, kLight, kMed, kMedLate, kHeavy, kGrab, kX, kSelf, kDodge, kGuard]:
		none = none and not bool(kr.left)
	ok(none, "... and nothing of it is left over afterwards, however it ended")
	var eOn: Array = _endings(1)
	var eOff: Array = _endings(0)
	ok(str(eOn[0]) == str(["flight", "signature", "left", "burst", "apart", "walk", "idle", "zip", "beam"]) and (eOff[0] as Array).is_empty(), "... kept through the same endings as B's (%s), and no send, set piece or break (%s); none with the switch off" % [", ".join(eOn[0]), ", ".join(eOn[1])])
	ok(String(kLeft.plant) == "stick carried" and _cueAt(oLeft, "charge_plant", 30) == "b carried" and String(kLeftOff.plant) == "", "... and either hand's is said to be held in place as its brawl ends (charge_plant), so the picture and the pad know")
	ok(String(kLeftOff.reason) == "brawl left" and String(kLightOff.reason) == "brawl apart" and String(kMed.reason) == "" and _why(oWalkOff, 30) == "brawl apart", "a charge lost with its brawl says so on its wind-up's end, and how the brawl ended ('%s', '%s')" % [String(kLeftOff.reason), String(kLightOff.reason)])
	# --- every charge lost outside a brawl has one named cause (rulings-2026-12-13.md section 1), a row an ending
	for lh in [["b", false], ["b", true], ["stick", false], ["stick", true]]:
		var isB: bool = String(lh[0]) == "b"
		var who: String = ("B" if isB else "the stick") + (", carried out of a brawl" if bool(lh[1]) else ", planted at range")
		var want: Array = [["dodge", 0, "dodge"], ["guard", 0, "guard"], ["strike", 0, "own flight strike"], ["burst", 0, "burst"], ["another", 0, "another attack"], ["driver", 0, "driver"], ["transform", 0, "transform"], ["ko", 0, "ko"],
			["hit", 2, "stagger"], ["launch", 2, "launch"], ["caught", 2, "caught"], ["beam", 2, "beam"], ["stagger", 3, "stagger"], ["way", 3, "stagger"], ["wayHit", 2, "stagger"], ["wayDodge", 0, "dodge"]]
		want.append(["press", 0, "another attack"])
		if isB:
			want.append(["wayShot", 2, "shot"])
		else:
			want.append(["back", 0, "taken back"])
		if bool(lh[1]):
			want.append(["reach", 4, "reach"])
		else:   # (the long flight from 8 bh, so there's a way in to be stopped on)
			want.append_array([["waySig", 2, "his signature"], ["wayFin", 2, "his blow"], ["wayLost", 3, "on the way"], ["wayGone", 4, "reach"]])
			if isB:
				want.append(["exchangeOff", 2, "his signature"])
		for w in want:
			var lr: Dictionary = _lose(String(lh[0]), bool(lh[1]), String(w[0]))
			var padWant: Array = [{2: "charge_broken", 3: "charge_lapsed"}[int(w[1])]] if isB and (int(w[1]) == 2 or int(w[1]) == 3) else []
			var toldWant: Array = ["taken"] if not isB and int(w[1]) == 2 else []   # (the stick's word for the pad: stick_refused, as in a brawl)
			var lateEnds: int = 0   # ends after the first that aren't a blow thrown (a fresh B he pressed, say)
			for k in range(1, (lr.ends as Array).size()):
				lateEnds += 1 if int(lr.ends[k][1]) != 1 else 0
			ok(bool(lr.ip) and not (lr.ends as Array).is_empty() and lateEnds == 0 and int(lr.ends[0][1]) == int(w[1]) and String(lr.ends[0][2]) == String(w[2]) and str(lr.pad) == str(padWant) and str(lr.told) == str(toldWant) and not bool(lr.left), "%s, ended by %s: said once, %d '%s' (%s; the pad %s, the stick's own cue %s)" % [who, String(w[0]), int(w[1]), String(w[2]), str(lr.ends), str(lr.pad), str(lr.told)])
		var went: Dictionary = _lose(String(lh[0]), bool(lh[1]), "go")
		var thrown: int = 0
		for en in went.ends:
			thrown += 1 if int(en[1]) == 1 else 0
		var wind: bool = isB or bool(lh[1]) or bool(DirExchange.pressCfg().get("padAnswers", false))   # (the stick's planted charge arrives as its request does, a light's press, with no wind-up to end; with press.padAnswers it arrives as a heavy, and has one)
		ok(bool(went.ip) and float(went.hit) > 0.0 and thrown == (1 if wind else 0) and (went.ends as Array).size() == thrown, "%s, let go in reach of him: thrown, it lands %.1f, and nothing is called lost (%s)" % [who, float(went.hit), str(went.ends)])
	var farR: Dictionary = _lose("b", false, "far")
	ok((farR.ends as Array).size() == 1 and int(farR.ends[0][1]) == 1, "B let go full from past the middle band flies in as the far charge, and is thrown (%s)" % str(farR.ends))
	# B let go on the very tick a brawl takes the charge goes, as if let go in that brawl (section 4): at each stage, what it lands is what the same release a tick later lands. Between the first flash and full a tick is worth a twelfth of
	# the way from the first stage's worth to the full one's.
	var chg: Dictionary = DirBrawl.cfg().heavy.charge
	for st in [["under the first flash", 14, int(chg.fromTicks) - 2, 0.0], ["between the first flash and full", int(chg.fromTicks) + 1, int(chg.fullTicks) - 3, 1.0], ["at full", int(chg.fullTicks) + 1, int(chg.maxTicks) - 4, 0.0]]:
		for byHow in ["light", "strike"]:
			var hit: int = -1
			var at: int = maxi(1, int(st[1]) - (3 if byHow == "light" else 20))   # (his blow brings a brawl on in a tick or two, his flight strike in a dozen or so)
			while at < int(st[2]) and hit < 0:
				var find: Dictionary = _handTick(byHow, at, -1, 0)
				if int(find.hand) >= int(st[1]) and int(find.hand) <= int(st[2]):
					hit = int(find.hand)
				else:
					at += 2
			var now: Dictionary = _handTick(byHow, at, hit, 0) if hit >= 0 else {"dmg": 0.0, "land": -1, "ends": []}
			var after: Dictionary = _handTick(byHow, at, hit, 1) if hit >= 0 else {"dmg": 0.0, "land": -1, "ends": []}
			var growth: float = float(st[3]) * (float(chg.worth[1]) - float(chg.worth[0])) / float(int(chg.fullTicks) - int(chg.fromTicks)) * DirBrawl._unit() * 1.5
			var d: float = float(after.dmg) - float(now.dmg)
			var same: bool = hit >= 0 and d > -0.05 and d < growth + 0.05 and (now.ends as Array).size() == 1 and (after.ends as Array).size() == 1 and int(now.ends[0][1]) == int(after.ends[0][1]) and String(now.ends[0][2]) == String(after.ends[0][2])
			var lands: bool = int(now.land) >= 0 and float(now.dmg) > 0.0 and int(now.ends[0][1]) == 1 if hit >= 0 else false   # (his flight strike is gone again 3 ticks after he arrives, before either can land: what becomes of it then is charge-chase's)
			ok(same and (lands or byHow == "strike"), "B let go on the tick %s takes it, %s (tick %d): it lands %.1f, and let go a tick later %.1f (%s)" % ["a brawl the rival starts" if byHow == "light" else "his flight strike", String(st[0]), hit, float(now.dmg), float(after.dmg), str(now.ends)])
	var met: int = -1
	var metR: Dictionary = {}
	for ahead in range(0, 36):
		var ws: Dictionary = _lose("b", false, "wayStrike", ahead)   # (his strike has to arrive while the player's on his way in: the press that does is looked for)
		if not (ws.ends as Array).is_empty() and String(ws.ends[0][2]) == "his flight strike":
			met = ahead
			metR = ws
			break
	ok(met >= 0 and int(metR.ends[0][1]) == 2 and not bool(metR.left), "B let go and met on its way in by the rival's flight strike says so (pressed %d ticks before the release: %s)" % [met, str(metR.get("ends", []))])
	_chasedRows(not quick and g7Off)
	_seenRows(10 if quick or not g7Off else 50)
	_besideRows(10 if quick or not g7Off else 50)
	_kindsRows()
	_countRows()
	ok(_whyK(kX, 30) == "1 flight strike", "a stick's charge that meets a flight strike is thrown, not lost, and says what it met (%s)" % _whyK(kX, 30))
	var bApart: Dictionary = _keepStick(1, "apart", 40, 80, "", true)
	var bLeft: Dictionary = _keepStick(1, "left", 40, 80, "", true)
	var bX: Dictionary = _keepStick(1, "x", 40, 80, "", true)
	var bOff: Dictionary = _keepStick(0, "apart", 40, 80, "", true)
	var bHeavy: Dictionary = _keepStick(1, "apart", 12, 80, "heavy", true)
	for bl in [["the beam held, apart at 40", bApart], ["... he boosts away", bLeft], ["... his flight strike X", bX], ["... the switch off", bOff], ["... apart at 12, then his heavy", bHeavy]]:
		print("      %s: ends %s, still held %s, fires at %d" % [String(bl[0]), String(bl[1].why), str(bl[1].held), int(bl[1].fired)])
	ok(bool(bApart.held) and bool(bLeft.held) and bool(bX.held) and bool(bOff.held) and int(bApart.fired) >= 80 and int(bLeft.fired) >= 80 and int(bX.fired) >= 80 and int(bOff.fired) >= 80 and String(bApart.why) == "apart" and String(bX.why) == "flight", "a beam held on RB and the stick lives through a brawl's end, switch or no switch, and fires when he lets go (at %d)" % int(bApart.fired))
	ok(int(bHeavy.fired) < 0, "... the control: the rival's heavy landing on the same hold ends it, and nothing fires")
	# --- the computer
	for lvl in ([] if quick else ["easy", "medium"]):
		var res: Array = []
		var nT: int = 100 if lvl == "easy" else g7Tries
		for on in ([1, 0] if g7Off else [1]):
			var acc: Array = [0, 0, 0, 0, 0, 0]
			for sd in range(1, nT + 1):
				var x: Array = _threeHolds(sd, lvl, on)
				acc[0] += 1 if bool(x[0]) else 0
				for k in range(1, 5):
					acc[k] += int(x[k])
				acc[5] += 1 if bool(x[5]) else 0
			res.append(acc)
		if not g7Off:
			res.append([-1, -1, -1, -1, -1, -1])   # (--ci: the switch-off comparison isn't run; -1 in the line)
		print("      %s, three holds in a row, %d tries: grabbed %d (switch off %d); its grabs %d, slips %d, guards %d, gives ground %d (off: %d, %d, %d, %d); a grab answering two holds running in %d tries (off %d)" % [lvl, nT, int(res[0][0]), int(res[1][0]), int(res[0][1]), int(res[0][2]), int(res[0][3]), int(res[0][4]), int(res[1][1]), int(res[1][2]), int(res[1][3]), int(res[1][4]), int(res[0][5]), int(res[1][5])])
		if lvl == "easy":
			ok(int(res[0][0]) < 15, "G7: on Easy three heavies held in a row are grabbed in fewer than 15 of 100 tries (%d; %d with the switch off)" % [int(res[0][0]), int(res[1][0])])
		ok(int(res[0][1]) < int(res[0][2]) + int(res[0][3]) + int(res[0][4]) and int(res[0][5]) == 0, "... at %s grabs are fewer than its other answers (%d against %d), and it never grabs answering two holds running" % [lvl, int(res[0][1]), int(res[0][2]) + int(res[0][3]) + int(res[0][4])])
	# --- computer matches
	var tells: int = 0
	var outN: int = 0
	var worst: float = -9.0
	var closest: int = 1 << 20
	for sd in range(1, (0 if quick else matches) + 1):
		var sc: Array = _scan(sd, "medium" if sd % 2 == 1 else "easy")
		tells += int(sc[0])
		outN += int(sc[1])
		worst = maxf(worst, float(sc[2]))
		closest = mini(closest, int(sc[3]))
	print("      %d computer matches of up to %d ticks, the switch on: %d grab tells, the widest gap at a tell %.2f bh, the closest two by one fighter %d ticks" % [matches, mticks, tells, worst, closest])
	if not quick:
		ok(outN == 0, "no grab tell begins from outside the catch's reach (%d tells)" % tells)
	if not quick:
		ok(closest >= int(gc.set["grapple.lockout"]), "no fighter starts two grabs inside the lockout (%d; the closest two %d apart)" % [int(gc.set["grapple.lockout"]), closest])
	DirAI.level = ""
	print("GRAB CHARGE: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
