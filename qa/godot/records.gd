extends SceneTree
## QA record producer for the GDScript sim (ADR 0006). Plays seeded AI-vs-AI matches and writes one plain record per match
## to a JSON file: outcome, collateral, tiers, time by biome, tempo (exchange lengths and gaps), director events read from the
## feed, every fx event type counted, and the wounds/hazard events kept in order. qa/godot/bands.js turns the records into
## band checks. Read-only with respect to sim/: it only calls the sim's public functions.
##   bash tools/godot-run.sh --path . --script res://qa/godot/records.gd -- <matches> <baseSeed> --arm=default --out=<abs path> [--capsec=900] [--cap=<tick safety>]
## Match i uses seed baseSeed+i. Arms are the sim's own (SimGolden.applyArm): default, swap, mirror-villain, mirror-hero, each with -flip.

const QaPlanet = preload("res://qa/godot/qa_planet.gd")
const STANCES: Array = ["AGGRESSIVE", "DEFENSIVE", "EVASIVE", "ESCAPE"]
## fx event types that carry game meaning rather than decoration: kept in order with their fields (wounds-plan.md, living destruction).
const KEEP_PREFIXES: Array = ["region_", "brink_", "finisher_", "rally", "ko", "hazard", "fire_", "landslide", "quake", "rift", "lava", "cloud", "front_", "wound", "tier_up", "hide_start", "found", "blitz", "volley", "decisive", "searching", "lock_lost", "launch_plan", "struggle_press", "limb_break", "mood_band", "act_change", "style_label", "building_hit"]
## fighter indices are meaningful at 0
const INDEX_FIELDS: Array = ["actor", "target", "winner", "loser", "owner"]
const KEEP_FIELDS: Array = ["kind", "chosen", "tick", "tier", "cover", "actor", "target", "region", "stage", "chance", "survived", "winner", "loser", "amount", "n", "cause", "owner", "kind", "front", "text", "x"]

var re_atk := RegEx.create_from_string("^([A-Z][A-Z0-9-]*) (LIGHT|HEAVY|SIG) vs (\\w+)$")
var re_beam := RegEx.create_from_string("^(.+) over (\\w+) \\((.+?)\\)(?: → (\\w+))?")   # since step 2b the tag has no outcome: it arrives as a beam_outcome event
var re_launch := RegEx.create_from_string("^LAUNCH: (.+)$")
var re_parry := RegEx.create_from_string("^([A-Z][A-Z0-9-]*) PARRIES$")
var re_chain := RegEx.create_from_string("^CHAIN x(\\d+) ended$")


func _init() -> void:
	var pos: Array = []
	var arm: String = "default"
	var out: String = ""
	var cap: int = 200000        # tick safety only; the match cap is in sim seconds (hit-stop ticks do not advance S.T)
	var capsec: float = 900.0     # the S4 ruling: 15:00 of sim time
	var start_mode: String = ""   # --start=crossing: World's demo start astride a crossing (setup.start); default off
	var wall: float = 300.0       # real seconds one match may take before it is ended as a timeout (rec.wallCapped)
	var budget: float = 5400.0    # real seconds the whole run may take before it stops starting matches (the runner then reports the batch as short)
	var level: String = ""        # the AI level for the run (DirAI.level): easy, medium or hard; "" follows data/director/ai.json
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--arm="):
			arm = a.substr(6)
		elif a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--wall="):
			wall = float(a.substr(7))
		elif a.begins_with("--budget="):
			budget = float(a.substr(9))
		elif a.begins_with("--capsec="):
			capsec = float(a.substr(9))
		elif a.begins_with("--level="):
			level = a.substr(8)
		elif a.begins_with("--cap="):
			cap = int(a.substr(6))
		elif a.begins_with("--start="):
			start_mode = a.substr(8)
		else:
			pos.append(a)
	var n: int = int(pos[0]) if pos.size() > 0 else 10
	var base: int = int(pos[1]) if pos.size() > 1 else 1
	if out == "" or not (arm.trim_suffix("-flip") in ["default", "swap", "mirror-villain", "mirror-hero"]):
		print("usage: bash tools/godot-run.sh --path . --script res://qa/godot/records.gd -- <matches> <baseSeed> --arm=<arm> --out=<file> [--capsec=<sim seconds>] [--cap=<ticks>]")
		quit(2)
		return
	if level != "":
		var dai = load("res://sim/director/ai.gd")   # loaded as a resource: a typed class reference would not parse on a sim before step 3 (no level)
		dai.set("level", level)
	for part in OS.get_environment("QA_FORCE").split(";", false):   # QA_FORCE=walk=1;visit=1: the tools switches of DirWalk and DirVisit (-1 the data, 0 off, 1 on), read once; the record carries them
		var kv: PackedStringArray = part.split("=")
		if kv.size() == 2 and kv[0].strip_edges() == "drop":   # drop=1|0: Encounter's ownMove.dropOnPress (park stray-beams), set in the loaded data for the whole run: 1 a waiting stick beam is dropped by a new press, 0 the old wait
			DirBeamPlay.frontCfg()["ownMove"]["dropOnPress"] = int(kv[1]) == 1
		elif kv.size() == 2:
			var sc = load({"walk": "res://sim/director/walk.gd", "visit": "res://sim/director/visit.gd"}.get(kv[0].strip_edges(), "res://sim/director/walk.gd"))
			sc.call("setForce", int(kv[1]))
	var recs: Array = []
	var t_proc: int = Time.get_ticks_msec()
	for i in range(n):
		if float(Time.get_ticks_msec() - t_proc) > budget * 1000.0:
			print("records: time budget of %d s used after %d of %d matches" % [int(budget), i, n])
			break
		recs.append(run_match(base + i, arm, cap, capsec, int(wall * 1000.0), start_mode))
		if QaPlanet.failed != "":
			quit(3)
			return
	var f := FileAccess.open(out, FileAccess.WRITE)
	f.store_string(JSON.stringify(recs))
	f.close()
	quit(0)


## One tick of the scripted human of QA_HUMAN (the host's order, as stickplay.gd does it). mash: left stick toward the foe, X every 8 ticks. push: the same, but the stick leans toward the nearest standing building
## within 6,000 units of the pair's midpoint when there is one (the wall-push lever reads this lean: data/director/launch.json walk).
func _human_step(S, hub: SimInputHub, mode: String, t: int, hs: Dictionary) -> void:
	var me = S.fighters[0]
	var foe = S.fighters[1]
	var dx: float = SimWrap.sdx(me.x, foe.x)
	var dy: float = foe.y - me.y
	var sx: float = signf(dx) if absf(dx) > 110.0 else 0.0
	var aimed: bool = false   # push: a standing building is in reach of the pair, so the stick leans to it and (mode push, not pushx) a string ends in B
	if mode == "push" or mode == "pushx":
		var mid: float = SimWrap.wrap(me.x + dx * 0.5)
		var best: int = -1
		var bd: float = 6000.0
		for bi in WorldStructures.near(S, mid, 6000.0):
			var b = S.buildings[bi]
			if not b.alive:
				continue
			var d: float = absf(SimWrap.sdx(mid, b.x)) - b.w * 0.5
			if d < bd:
				bd = d
				best = bi
		if best >= 0:
			var tx: float = SimWrap.sdx(me.x, S.buildings[best].x)
			sx = signf(tx) if absf(tx) > 110.0 else sx
			aimed = true
	hub.pad_stick(0, sx, signf(dy) if absf(dy) > 40.0 else 0.0)
	# push (EP 2026-11-07, Encounter's city diagnosis): the lean only carries a blow; the slam needs a knock-back, so with a building aimed at the string is three X presses, then B held 46 ticks and let go
	# (the send, as sim/director/tools/walk_check.gd throws it), then the send's flight is left alone until the cycle (150 ticks) comes round. Without a building in reach it is the plain mash. pushx is the X-only lean of the first read.
	var cyc: int = t % 150
	var withB: bool = mode == "push" and (aimed or hs.b)
	# rbeam (EP brief 2026-11-08, the beam baseline): a beam from RB and the right stick toward him, as the scheme has it: every 240 ticks RB goes down at tick 14, the right stick leans toward him from tick 20 to 92 (past stage 3 at about 46 ticks)
	# and RB comes up at 100; X is left alone in those ticks and mashed (left stick toward him) the rest of the time.
	var ph: int = t % 240
	var rbHold: bool = mode == "rbeam" and ph >= 14 and ph < 100
	var xOk: bool = ((not withB) or cyc < 24) and not rbHold
	var m8: int = t % 8
	if m8 == 0 and not hs.x and xOk:
		hs.x = true
		hs.xT = t   # the tick of the human's last X press, for the stray-beam count (a press after a release)
		hub.pad_button(0, "west", true)
	elif hs.x and (m8 == 4 or not xOk):
		hs.x = false
		hub.pad_button(0, "west", false)
	if withB:
		if cyc == 30 and not hs.b:
			hs.b = true
			hs.bn = int(hs.bn) + 1
			hub.pad_button(0, "east", true)
		elif hs.b and cyc >= 76:
			hs.b = false
			hub.pad_button(0, "east", false)
	elif hs.b:
		hs.b = false
		hub.pad_button(0, "east", false)
	if mode == "rbeam":
		if rbHold and not hs.rb:
			hs.rb = true
			hs.rbn = int(hs.rbn) + 1
			hub.pad_button(0, "rb", true)
		elif not rbHold and hs.rb:
			hs.rb = false
			hub.pad_button(0, "rb", false)
		var rsx: float = signf(dx) if (rbHold and ph >= 20 and ph < 92 and absf(dx) > 110.0) else 0.0
		if rsx != 0.0:
			hs.rsOn = true
		elif hs.get("rsOn", false):
			hs.rsOn = false
			hs.relT = t   # the tick the right stick came back to rest: the release of the stick beam
		hub.pad_stick_right(0, rsx, 0.0)
	hub.set_humans(me.ai == null, foe.ai == null)
	hub.set_struggle(0, SimDir.inStruggle(S, me))
	var it: SimIntent = hub.intent(0)
	var pausing: bool = S.pause.left > 0
	if SimCore.step(S, [it, null]):
		hub.consumed()
	elif pausing:
		if S.pause.left > 0:
			hub.drop_edges()
		else:
			hub.resume()
	hub.on_events(S.out.fx)


## One tick of the two reads of the EP's brief of 2026-11-08 (the beam baseline and the close-fight control table). Read-only: nothing here touches the sim.
## rec.beamGeo: one row a beam fired: t (tick), a (the shooter), ai (shooter is the computer), dai (the target is), rng (true distance at the fire), dx (signed, shooter to target), dy (target minus shooter), dz,
##   ta/td (tiers), wide (fired wide of him, DirBeamAim), win (ticks hand to arrival from the beam_window cue, -1 none), out (beam_outcome kind: HIT, DODGE, GUARD, CLASH, ESCAPE, DEFLECT; "STRUGGLE" when a late answer
##   started a struggle instead; "" none seen), ot (the tick of the outcome), dstate (the target's state at the fire).
## rec.ctl: ticks by category for each fighter, [slot 0, slot 1]; rec.ctlMin: by match minute {n, cant0, cant1}. Categories, first that holds: "launched" (launched or dropped), "down", "stunned" (stunTicks above 0),
##   "exchange" (in a planned exchange that is not a brawl, or a brawl's set piece: a signature, a beam, a finisher), "queued" (a press waiting in act.queue), "brawl" (in the brawl, where the magnet holds the pair at contact
##   and every press is a blow), "free". CAN'T ACT on a press = launched + down + stunned + exchange + queued; the brawl is able to act and is listed apart.
func _qa_tick(S, rec: Dictionary, n: int) -> void:
	if not rec.has("beamGeo"):
		rec["beamGeo"] = []
		rec["ctl"] = {}
		rec["ctlMin"] = {}
		rec["_win"] = [-1, -1]
		rec["cityHits"] = []   # every building_hit of a body (cityHold read, EP 2026-11-20): t, victim, outcome, z (depth at the hit), spd, pre-vx; then bounced (its vx flipped against the way it was going, at 10% or more of its speed, within 40 ticks), pauseMax (the longest fight freeze within 40 ticks), homeTicks (ticks until its depth was within a tenth of the hit depth, or 300), homeAir (it was still launched when it got home)
		rec["_pvx"] = [0.0, 0.0]
		rec["pauseTicks"] = 0
		rec["launchGeo"] = []   # every launch: t, by (the sender), sent, ux/uy (the direction the sim set), amt (the speed asked of doLaunch: 1.0 is a curve, DirArc.send), side (the sent body's place against the sender, signed), face, plan (the planner's pick within 120 ticks), ai
	var fs2: Array = S.fighters
	var beams: Array = rec.beamGeo
	for e in S.out.fx:
		if e.type == "beam_outcome":
			var oa: int = int(e.actor)
			for bi in range(beams.size() - 1, -1, -1):
				if int(beams[bi].a) == oa and str(beams[bi].out) == "":
					beams[bi].out = str(e.kind)
					beams[bi].ot = n
					break
		elif e.type == "building_hit":
			var bv: int = int(e.actor)
			if bv >= 0 and bv < 2:
				rec.cityHits.append({"t": n, "v": bv, "out": str(e.get("outcome")), "z": snappedf(float(e.z), 1.0), "spd": snappedf(float(e.get("spd")), 0.01), "pvx": snappedf(float(rec._pvx[bv]), 1.0), "bounced": false, "pauseMax": 0, "homeTicks": -1, "homeAir": false, "_run": 0})
		elif e.type == "launch_plan":
			rec["_lp"] = [n, str(e.chosen)]
		elif e.type == "launch":
			var lb: int = int(e.target)
			var ls: int = int(e.actor)
			if lb >= 0 and lb < 2 and ls >= 0 and ls < 2:
				var lp: Array = rec.get("_lp", [-100000, ""])
				rec.launchGeo.append({"t": n, "by": lb, "sent": ls, "ux": snappedf(float(e.ux), 0.01), "uy": snappedf(float(e.uy), 0.01), "amt": snappedf(float(e.amount), 0.1), "side": snappedf(SimWrap.sdx(fs2[lb].x, fs2[ls].x), 1.0),
					"face": float(fs2[lb].face), "plan": str(lp[1]) if n - int(lp[0]) < 120 else "", "ai": fs2[lb].ai != null})
		elif e.type == "cue":
			var k: String = str(e.kind)
			if k == "beam_window" and str(e.text) == "start":
				rec["_win"][int(e.actor) & 1] = int(e.n)
			elif k == "beam_fire":
				var a: int = int(e.actor)
				if a < 0 or a > 1:
					continue
				var A = fs2[a]
				var D = fs2[1 - a]
				beams.append({"t": n, "a": a, "ai": A.ai != null, "dai": D.ai != null, "rng": snappedf(absf(SimWrap.sdx(A.x, D.x)), 1.0), "dx": snappedf(SimWrap.sdx(A.x, D.x), 1.0), "dy": snappedf(D.y - A.y, 1.0), "dz": snappedf(float(D.z) - float(A.z), 1.0),
					"ta": int(A.tier), "td": int(D.tier), "wide": false, "win": int(rec["_win"][a]), "out": "", "ot": -1, "dstate": str(D.state)})
				rec["_win"][a] = -1
			elif k == "stick_refused" and str(e.text) == "beam" and int(e.actor) == 0:   # a stick beam the game held or refused: the reason is its source (soon, late, ki, replaced)
				var sr: Dictionary = rec.get("strayRef", {})
				sr[str(e.get("source"))] = int(sr.get(str(e.get("source")), 0)) + 1
				rec["strayRef"] = sr
			elif k == "beam_stage" and int(e.actor) == 0:   # slot 0's stick beam was thrown: LATE when slot 0 pressed X after the stick came to rest and before now (EP brief 2026-11-13, stray-beams acceptance 3)
				rec["strayFires"] = int(rec.get("strayFires", 0)) + 1
				var hr: int = int(rec.get("_hsrel", -1))
				if hr >= 0 and int(rec.get("_hsx", -1)) > hr and n - hr > 3:
					rec["strayLate"] = int(rec.get("strayLate", 0)) + 1
					var sg: Array = rec.get("strayGaps", [])
					sg.append(n - hr)
					rec["strayGaps"] = sg
			elif k == "beam_wide" and not beams.is_empty():
				beams[beams.size() - 1].wide = true
			elif k == "beam_struggle" and str(e.text) == "start":
				for bi in range(beams.size() - 1, -1, -1):
					if str(beams[bi].out) == "" and n - int(beams[bi].t) < 200:
						beams[bi].out = "STRUGGLE"
						beams[bi].ot = n
						break
	var pz: bool = S.pause.left > 0 or not bool(rec.get("_stepped", true))
	if pz:
		rec.pauseTicks = int(rec.pauseTicks) + 1
	for ch in rec.cityHits:
		var age: int = n - int(ch.t)
		if age < 0 or age > 300:
			continue
		var bf = fs2[int(ch.v)]
		if age >= 3 and age <= 40:
			var pv: float = float(ch.pvx)
			if absf(pv) > 1.0 and bf.vx * pv < 0.0 and absf(bf.vx) >= 0.10 * absf(pv):
				ch.bounced = true
			if pz:
				ch._run = int(ch._run) + 1
				ch.pauseMax = maxi(int(ch.pauseMax), int(ch._run))
			else:
				ch._run = 0
		if int(ch.homeTicks) < 0 and age >= 1 and absf(float(bf.z)) <= 0.1 * absf(float(ch.z)):
			ch.homeTicks = age
			ch.homeAir = str(bf.state) == "launched"
	for bi2 in range(2):
		rec._pvx[bi2] = fs2[bi2].vx
	var ex = DirBrawl.exOf(S)
	var brawl_on: bool = ex != null and DirBrawl.isBrawl(ex) and ex.branch == "" and not DirBrawl._setPiece(ex)
	var mn: String = str(n / 3600)
	var cm: Dictionary = rec.ctlMin
	var cell: Dictionary = cm.get(mn, {"n": 0, "cant0": 0, "cant1": 0})
	cell.n = int(cell.n) + 1
	for i in range(2):
		var f = fs2[i]
		var cat: String = "free"
		if f.state == "launched" or f.state == "dropped":
			cat = "launched"
		elif f.state == "down":
			cat = "down"
		elif f.stunTicks > 0:
			cat = "stunned"
		elif ex != null and (ex.A == f or ex.D == f):
			cat = "brawl" if brawl_on else "exchange"
		elif not f.act.queue.is_empty():
			cat = "queued"
		if cat == "brawl" and not f.act.queue.is_empty():
			cat = "brawl"
		var row: Array = rec.ctl.get(cat, [0, 0])
		row[i] = int(row[i]) + 1
		rec.ctl[cat] = row
		if cat != "free" and cat != "brawl":
			cell["cant" + str(i)] = int(cell["cant" + str(i)]) + 1
	cm[mn] = cell


func run_match(seed: int, arm: String, cap: int, capsec: float, wall_ms: int = 300000, start_mode: String = "") -> Dictionary:
	var S := SimCore.createSim()
	var hum: String = OS.get_environment("QA_HUMAN")   # QA_HUMAN=mash|push: slot 0 is a scripted human on the real input hub (X every 8 ticks, the left stick toward the foe; push: toward the nearest standing building by the pair), the AI is slot 1. DirWalk reads only a human slot (f.ai != null returns), so the wall-push lever needs one
	var hub: SimInputHub = null
	var hbase: Dictionary = ({"start": start_mode} if start_mode == "crossing" else {})
	var ai0: Dictionary = {}
	if hum != "":
		hub = SimInputHub.new()
		hbase = hub.setup().duplicate()
		if start_mode == "crossing":
			hbase["start"] = "crossing"
		ai0 = {"p1": false, "p2": true}
	SimCore.newMatch(S, seed, ai0, QaPlanet.setup(seed, hbase))   # QA_PLANET: a planet ring (qa_planet.gd); unset, the hand-made world
	var lsu: Dictionary = QaPlanet.setup(seed, hbase)
	var lai = load("res://sim/director/ai.gd")
	var level_played: String = str(lsu.get("aiLevel", lai.get("level")))
	if level_played == "" and lai.has_method("skill"):
		level_played = str(lai.skill().get("level", ""))   # the data's own level
	if hub != null:
		hub.set_pad_has_right_stick(0, true)
	var hs := {"x": false, "b": false, "bn": 0, "rb": false, "rbn": 0}
	var visited := {}   # place id -> true (see the loop below)
	var place_seen := {}    # place id -> true once a fighter has been within plans.farReach of one of its buildings (tested every 30 ticks): the places the fight reached
	var place_falls := {}   # place id -> buildings fallen there by the fight's higher tier at the fall, [t1, t2, t3, t4]
	var place_reach: float = float(WorldField.data().get("plans", {}).get("farReach", 9000.0))
	# 15.places.low (rulings-2026-12-05.md section 3): a settlement is World's place (Building.place); the places reached are World's rule (docs/world/places-reached.md: the first ring's from tick 0, a far
	# place once a fighter has been within place_reach of it); a fall is LOW-TIER only if the fight was at tier 1 or 2 at every stage change of that building up to and at its fall; falls are read from the
	# buildings (a blast past the event cap folds its falls into a count and emits no building_fall each). The old count (the fall event's tier) is kept as worstLowOld, beside it.
	var pl_stage := {}    # building index -> the highest fight tier at a stage change of it
	var pl_dead := PackedByteArray()
	pl_dead.resize(S.buildings.size())
	var pl_lost: int = int(S.world.structuresLost)
	var pl_low := {}      # place id -> low-tier falls by the building's whole life
	if QaPlanet.fellBack(S, seed):   # the slice failed and the match is the hand-made world: stop, never play it as a ring
		return {}
	if start_mode == "town":   # a start in town (Game Design 2026-11-06: sends 4 to 8 from a town start): both fighters start in a first-ring place of three buildings or more, the seed picking which; --start=crossing does nothing on a planet ring (59 of 60 matches identical to no start, 2026-11-07)
		var tn: int = S.buildings.size()
		if not S.fieldRecs.is_empty():
			var tinfo: Array = WorldCollateral._farInfo(S)
			if int(tinfo[0]) >= 0:
				tn = int(tinfo[0])
		var tpl: Dictionary = {}
		for tbi in range(tn):
			var tb = S.buildings[tbi]
			var tid: int = int(tb.place)
			if not tpl.has(tid):
				tpl[tid] = []
			tpl[tid].append(tb.x)
		var tids: Array = []
		for tid in tpl:
			if tpl[tid].size() >= 3:
				tids.append(tid)
		tids.sort()
		if tids.size() > 0:
			var txs: Array = tpl[tids[seed % tids.size()]]
			var tsum: float = 0.0
			for tx in txs:
				tsum += SimWrap.sdx(txs[0], tx)
			var tx0: float = SimWrap.wrap(txs[0] + tsum / float(txs.size()))
			S.fighters[0].x = tx0
			S.fighters[1].x = SimWrap.wrap(tx0 + 300.0)
	if start_mode == "city":   # both fighters start in a city (Encounter's wall kick probe does the same): the seed picks the spot, so wall slams are common
		var cxs := []
		var cx := 0.0
		while cx < 153600.0:
			if WorldBiomes.biomeAt(cx) == "city":
				cxs.append(cx)
			cx += 200.0
		if cxs.size() > 0:
			var cx0: float = float(cxs[seed % cxs.size()])
			S.fighters[0].x = cx0
			S.fighters[1].x = SimWrap.wrap(cx0 + 300.0)
	SimGolden.applyArm(arm, S.fighters)
	var ring: Dictionary = {}
	if OS.get_environment("QA_PLANET") != "":   # the ring a planet match is fought on (qa_planet.gd): its planet, touch, generation, columns and sea share at the start
		var su: Dictionary = QaPlanet.setup(seed)
		var sea: int = 0
		for c in range(S.arenaCols):
			if WorldTerrain.seaAt(S, (float(c) + 0.5) * SimConst.COL):
				sea += 1
		ring = {"planet": su.planet, "touch": su.touch, "gen": su.planetGen, "cols": S.arenaCols, "sea": snappedf(float(sea) / float(max(S.arenaCols, 1)), 0.001)}
	var fs: Array = S.fighters
	var slot := {}
	for i in range(fs.size()):
		slot[fs[i].name] = i
	var rec := {"seed": seed, "arm": arm, "names": [fs[0].name, fs[1].name], "attacks": {"light": 0, "heavy": 0, "sig": 0}, "ambush": 0,
		"launches": {}, "melee": {}, "beams": [], "parries": [0, 0], "chains": [], "hides": [0, 0], "found": 0, "seam": 0, "maxMove": 0.0,
		"bad": "", "koAt": -1.0, "winner": -1, "maxTier": [1, 1], "lowSec": 0.0, "lowCas": 0.0, "casByTier": [0.0, 0.0, 0.0, 0.0, 0.0],
		"fightSec": {}, "dmgVictim": [0.0, 0.0], "batteredIn": 0.0, "breathWear": 0.0, "casTimeline": [], "slides": [], "landings": {"brunt": 0, "water": 0, "slide": 0, "slam": 0, "bounce": 0, "stop": 0, "wall": 0, "caught": 0, "other": 0}, "landingsAll": {"brunt": 0, "water": 0, "slide": 0, "slam": 0, "bounce": 0, "stop": 0, "wall": 0, "caught": 0, "other": 0}, "cues": {}, "bh": {}, "cueText": {}, "doubleHits": 0, "doubles": [], "brawl": {"ends": {}, "blows": {}, "staggers": {}, "tradeBreaks": 0, "lens": [], "nblows": []}, "strTimeline": [], "dmgByKind": {}, "maxPlayGap": 0.0, "exEnds": {}, "exEndEvents": {}, "flowMax": [0, 0], "flowTo3": [0, 0], "firstContact": {}, "liftsSeen": {}, "reachFlat": [], "reach": {"buried": 0, "n": 0, "far": 0, "maxD": 0.0, "tall": 0, "tallFlat": 0, "maxDy": 0.0}, "heavyLanded": [0, 0], "heavyClashWins": [0, 0], "slideShort": 0, "slideShortPl": 0, "lips": 0, "journeys": {"durSeen": false, "halted": 0, "tumbleSeen": 0, "jn": 0, "tumbledEnd": 0, "jbounced": 0, "jbounces": 0, "n": 0, "capped": 0, "long": 0, "anyBounce": 0, "bounced": 0, "bounces": 0, "tumbled": 0, "lips": 0}, "impactCraters": 0, "skims": 0, "longHaul": 1500.0 * SimConst.TRAV_LAUNCH, "dmgByRegion": {}, "underSec": 0.0, "tierT": [0.0, -1.0, -1.0, -1.0, -1.0], "flights": [], "hiddenSec": [0.0, 0.0], "exLens": [], "exGaps": [], "fxCounts": {}, "swings": [], "events": [], "pow": {"has": false, "n": [0, 0], "full": [0, 0]}, "fronts": 0, "care": [float(fs[0].care), float(fs[1].care)], "start": start_mode, "human": hum, "force": OS.get_environment("QA_FORCE"), "rally": {"has": false, "dazes": 0, "dazeSrc": {}, "sells": 0, "sellKinds": {}, "opens": 0, "techs": 0, "autoTechs": 0, "ends": [], "seqs": []}}
	var prev_x: Array = [fs[0].x, fs[1].x]
	# the zip (docs/design/melee-press-feel.md section 2c; docs/director/brawl-plan.md section 7.4): one record a zip, from the zip_light or zip_heavy cue to its zip_end;
	# the build may not have it yet, and then the list stays empty
	var prev_ki: Array = [fs[0].ki, fs[1].ki]
	var dpend: Array = []              # C1's double hits waiting for their landing and their slide (brawl-plan.md section 9.2: the double_hit cue, n the landing tick)
	var zopen := {}                    # the zipper's index -> its open zip's index in rec.zips
	var zclosed := {}                  # the zipper's index -> the zip that ended in this tick (zip_end is read before the feed, so the printed price needs it)
	var wsb = load("res://sim/world/structures.gd")
	var can_block: bool = false
	if wsb != null:
		for mth in wsb.get_script_method_list():
			if String(mth.name) == "blockedAt":
				can_block = true
	rec["level"] = level_played   # the computer's level for the match: easy, medium or hard
	rec["zips"] = []
	rec.brawl["zipBlows"] = 0   # brawl blows that are a zip's or a flight strike's own (source "zip"), counted in brawl.blows too
	rec["kiSpent"] = [0.0, 0.0]
	rec["drops"] = {"start": 0, "land": 0, "end": 0}
	rec["zipBrawlViol"] = 0
	rec["zipBrawlTexts"] = {}
	var was_launched: Array = [false, false]
	var ended: Array = [false, false]   # a flight ended this tick: its open launch takes the class of the contact if no event named one
	var new_fl: Array = []   # launch events of this tick
	var lift: Array = [null, null]   # the open flight off terrain of each fighter: {tick, cause}; counted as seen once it has been in the air 10 ticks (balance-targets 20, second landing ruling)
	var at_on: bool = OS.get_environment("QA_AUTOPSY") == "1"   # the autopsy below is written to the record as the field "at" only when QA_AUTOPSY=1: normal runs keep their record shape (QA_AUTOPSY=1 node qa/godot/run-arm.js ...; docs/qa/rally-read-fa6f727a.md, second addendum)
	var at_dv: Dictionary = {}   # the autopsy (2026-10-26, GD 10-26 item 34): damage by "victim|his state|kind"
	var at_lt: Array = []       # ... every launch: [tick, sent, launcher, sent hp share, launcher hp share]
	var at_lpw: Array = []      # ... every launch_power cue: [tick, launcher, power, kind]
	var at_lc: Array = []       # ... every launcher thrown (launcher_close used): [tick, slot, the opening's reason]
	var at_open: Array = ["", ""]   # ... the reason of each slot's last launcher_open
	var at_pops: Array = []     # ... every pop: [tick, launcher, kind]
	var at_ko: int = -1         # ... the tick of the KO
	var at_dc: Dictionary = {}   # v2: damage by "victim|context": pop, launcher blow, rally link, full-launch landing, other landing, energy, brawl, other
	var at_link: Array = []     # v2: [tick, body] of every rally link (not the opening send)
	var pop_until: Array = [-1, -1]
	var lc_t: Array = [-100, -100]
	var link_t: Array = [-100, -100]
	var last_full: Array = [0, 0]
	var rl_cur: Array = []        # the rally running: the base kinds of its links so far (Encounter's cue rally_link; the park docs/director/pending/rally, switch rally.enabled)
	var rl_turn_t: int = -1000   # the tick of the last rally_turn: the send that follows it continues the rally
	var rl_all_n: int = 0          # the links of the hands that already ended "turned" (the rally goes on in the other's hands: Encounter's probe counts it once, with the last hands' links)
	var rl_all_dur: int = 0        # ... and their live ticks
	var rl_auto: bool = false    # the rally running had a tech by itself (repetition: rally_tech with k 1)
	var rl_ticks: Array = []     # the ticks at which a link (not an opening send) landed: the launch_power cues at these ticks are links' sends
	var lp_list: Array = []      # [tick, actor, full] of every launch_power cue
	var flight_nf: Array = []   # [the flight's record, its launch record]: "brunt" is set on the flight at the end, when the launch's first contact is known
	var last_fl: Array = [null, null]   # the latest launch of each fighter, for the bounce, lip and tumble counts of its journey
	var open_fl: Array = []   # launches whose first contact has not been seen: {"v": victim index, "cls": ""}; balance-targets 18 (one landing class per launch)
	var launch_x: Array = [0.0, 0.0]
	var prev_t: float = 0.0
	var prev_cas: float = 0.0
	var prev_wear: Array = [[0, 0, 0, 0], [0, 0, 0, 0]]
	var last_sec: int = 0
	var prev_ex = null
	var closing: bool = false          # an exchange closed this tick: its ending is read once the tick's events are in
	var closing_kind: String = ""
	var ex_launch: bool = false        # a launch happened inside the running exchange
	var last_play: float = 0.0         # the last strike, blast, charge or taunt of either fighter (agency pass 14: a gap is 10 s without one)
	var max_gap: float = 0.0
	var ex_end_ev: String = ""         # the exchange_end event of the closing exchange
	var ex_end_evs: Dictionary = {}
	var ex_decided: bool = false       # a launch_plan was sent inside the running exchange: it reached a launch decision
	var ex_end_kind: String = ""       # an `exchange_end {actor, kind: continue | knockback | launch}` event, once the agency pass has them
	var ex_start: float = 0.0
	var last_release: float = -1.0
	var ticks: int = 0
	var wall0: int = Time.get_ticks_msec()
	var walled: bool = false
	while ticks < cap and (S.T < capsec or S.game.ko != null) and not (S.game.ko != null and S.game.koT > 3.0):
		if (ticks & 255) == 0 and Time.get_ticks_msec() - wall0 > wall_ms:
			walled = true
			break
		rec["_pp"] = [fs[0].x, fs[0].y, fs[1].x, fs[1].y]   # for a flight strike's fastest tick
		if hub != null:
			_human_step(S, hub, hum, ticks, hs)
			rec["humanB"] = int(hs.bn)
			rec["humanRB"] = int(hs.rbn)
			rec["_hsrel"] = int(hs.get("relT", -1))
			rec["_hsx"] = int(hs.get("xT", -1))
		else:
			rec["_stepped"] = SimCore.step(S)   # false on a hit-stop tick (the clock was held): the wall's fight freeze is the clock hold, not a set-piece pause
		ticks += 1
		if ticks % 30 == 1:
			for ri in range(2):
				for rbi in WorldStructures.near(S, fs[ri].x, place_reach):
					var rb = S.buildings[rbi]
					if absf(SimWrap.sdx(fs[ri].x, rb.x)) <= place_reach:
						place_seen[int(rb.place)] = true
		var pl_ft: int = maxi(int(fs[0].tier), int(fs[1].tier))
		for pe in S.out.fx:   # stage changes first: a fall's own stage change is emitted just after its building_fall, in the same tick
			if pe.type == "building_stage":
				pl_stage[int(pe.b)] = maxi(int(pl_stage.get(int(pe.b), 0)), pl_ft)
		if int(S.world.structuresLost) != pl_lost:
			pl_lost = int(S.world.structuresLost)
			if pl_dead.size() < S.buildings.size():
				pl_dead.resize(S.buildings.size())
			for pbi2 in range(S.buildings.size()):
				if pl_dead[pbi2] == 0 and not S.buildings[pbi2].alive:
					pl_dead[pbi2] = 1
					if maxi(pl_ft, int(pl_stage.get(pbi2, 0))) <= 2:
						pl_low[int(S.buildings[pbi2].place)] = int(pl_low.get(int(S.buildings[pbi2].place), 0)) + 1
		for e in S.out.fx:   # a place is VISITED once a fighter within 1,500 units of one of its buildings (true ground distance over the footprint, depth included) was there as it fell (Game Design 2026-11-06: broken by contact)
			if e.type == "building_fall":
				var fb = S.buildings[int(e.b)]
				var pf: Array = place_falls.get(int(fb.place), [0, 0, 0, 0])
				pf[clampi(maxi(int(fs[0].tier), int(fs[1].tier)), 1, 4) - 1] += 1
				place_falls[int(fb.place)] = pf
				var near_f: bool = false
				for fi in range(2):
					var fdx: float = maxf(absf(SimWrap.sdx(fs[fi].x, fb.x)) - fb.w * 0.5, 0.0)
					var fdz: float = maxf(absf(float(fs[fi].z) - float(fb.z)) - fb.d * 0.5, 0.0)
					if sqrt(fdx * fdx + fdz * fdz) <= 1500.0:
						near_f = true
				if near_f:
					visited[int(fb.place)] = true
				else:
					rec["fallsFar"] = int(rec.get("fallsFar", 0)) + 1
		_qa_tick(S, rec, ticks)   # EP brief 2026-11-08: every beam with its geometry and outcome, and the ticks each fighter cannot act on a press, by state
		var dT: float = S.T - prev_t
		prev_t = S.T
		if S.game.ko != null and rec.koAt < 0.0:
			at_ko = S.tick
			rec.koAt = S.T
			rec.winner = 1 - fs.find(S.game.ko)
		var top: int = 1
		for i in range(2):
			var f = fs[i]
			if not (is_finite(f.x) and is_finite(f.y) and is_finite(f.hp) and is_finite(f.ki)):
				rec.bad = "NaN in %s at %.2f s" % [f.name, S.T]
			if f.x < 0.0 or f.x >= SimConst.W:
				rec.bad = "%s x %f outside [0, W)" % [f.name, f.x]
			if absf(f.x - prev_x[i]) > SimConst.HALF:
				rec.seam += 1
			rec.maxMove = maxf(rec.maxMove, absf(SimWrap.sdx(prev_x[i], f.x)))
			prev_x[i] = f.x
			rec.maxTier[i] = maxi(rec.maxTier[i], int(f.tier))
			top = maxi(top, int(f.tier))
			if S.game.ko == null:
				var b: String = WorldBiomes.biomeAt(f.x)
				rec.fightSec[b] = rec.fightSec.get(b, 0.0) + dT
				if i == 0 and S.tick % 30 == 0:   # time near a building (Game Design 2026-11-02, the too-clean read): the pair midpoint with a standing structure within 1,500 units, sampled twice a second; QA's definition
					var nmid: float = SimWrap.wrap(fs[0].x + SimWrap.sdx(fs[0].x, fs[1].x) * 0.5)
					rec.nearN = int(rec.get("nearN", 0)) + 1
					if not WorldStructures.along(S, SimWrap.wrap(nmid - 1500.0), SimWrap.wrap(nmid + 1500.0), 0.0).is_empty():
						rec.nearHit = int(rec.get("nearHit", 0)) + 1
					# Game Design 2026-11-06: the pair midpoint within 1,500 units of a standing building's footprint by true ground distance (x wrapped, depth z), and no higher than 1,500 above its top
					var nz: float = (float(fs[0].z) + float(fs[1].z)) * 0.5
					var ny: float = (fs[0].y + fs[1].y) * 0.5
					rec.nearN2 = int(rec.get("nearN2", 0)) + 1
					var hit2: bool = false
					for nbi in WorldStructures.near(S, nmid, 3000.0):
						var nb = S.buildings[nbi]
						if not nb.alive:
							continue
						var ndx: float = maxf(absf(SimWrap.sdx(nmid, nb.x)) - nb.w * 0.5, 0.0)
						var ndz: float = maxf(absf(nz - float(nb.z)) - nb.d * 0.5, 0.0)
						if sqrt(ndx * ndx + ndz * ndz) <= 1500.0 and ny - (WorldStructures.baseY(S, nb) + WorldStructures.curH(nb)) <= 1500.0:
							hit2 = true
							break
					if hit2:
						rec.nearHit2 = int(rec.get("nearHit2", 0)) + 1
				if f.hidden:
					rec.hiddenSec[i] += dT
				if f.y < 0.0 and b == "ocean":
					rec.underSec += dT
			# launch flights: horizontal travel and whether the landing is in another biome
			var now_launched: bool = f.state == "launched"
			if now_launched and not was_launched[i]:
				launch_x[i] = f.x
			elif was_launched[i] and not now_launched:
				ended[i] = true
				var fdict := {"travel": snappedf(absf(SimWrap.sdx(launch_x[i], f.x)), 0.1), "newBiome": WorldBiomes.biomeAt(launch_x[i]) != WorldBiomes.biomeAt(f.x)}
				rec.flights.append(fdict)
				flight_nf.append([fdict, last_fl[i]])   # its launch record, whose class is settled by the end of the match
			# first contact by kind (docs/director/landing-mix.md): a launched fighter whose slide has begun took a slide at his first ground contact, however short it runs and even if it ends against a rise (the stop dent digs a crater before the `slide` event, which is why the event order cannot name the class)
			if now_launched and f.slide > 0.0:
				_land(open_fl, i, "slide")
			was_launched[i] = now_launched
		for tt in range(2, 5):
			if top >= tt and rec.tierT[tt] < 0.0:
				rec.tierT[tt] = S.T
		# casualties by the higher of the two tiers; "low" is both fighters at tier 2 or below
		var dcas: float = S.world.casualties - prev_cas
		prev_cas = S.world.casualties
		if dcas != 0.0 or top <= 2:
			rec.casByTier[clampi(top, 1, 4)] += dcas
		# wear taken inside the battered band (60 to 90): the denominator of the second-breath band (balance-targets 8)
		var wear0 = fs[0].get("wear")
		if wear0 != null:
			for i in range(2):
				for ri in range(4):
					var w: int = fs[i].wear[ri]
					if w > prev_wear[i][ri]:
						var band: int = mini(w, SimWounds.STAGE_AT[2]) - maxi(prev_wear[i][ri], SimWounds.STAGE_AT[1])
						if band > 0:
							rec.batteredIn += float(band) / SimWounds.WEAR_SCALE
					prev_wear[i][ri] = w
		# casualty timeline for the rolling-budget and ceiling tests (balance-targets 4b): [second, share of the starting population lost, higher tier]
		if int(S.T) > last_sec:
			last_sec = int(S.T)
			rec.casTimeline.append([last_sec, snappedf(S.world.casualties / S.world.pop0, 0.0001), top])
			rec.strTimeline.append([last_sec, int(S.world.structuresLost), top])   # structures lost by the second, with the higher tier: the per-tier structure rates (agency pass 15.6)
		if top <= 2 and S.game.ko == null:
			rec.lowSec += dT
			rec.lowCas += dcas
		# exchange tempo: length of each exchange (request to release) and the gap before the next request
		if S.dirS.ex != prev_ex:
			if prev_ex != null:
				rec.exLens.append(snappedf(S.T - ex_start, 0.001))
				last_release = S.T
				closing_kind = str(prev_ex.kind)   # finalised after this tick's events, so a launch on the closing tick still counts for it
				closing = true
			if S.dirS.ex != null:
				ex_start = S.T
				if last_release >= 0.0:
					rec.exGaps.append(snappedf(S.T - last_release, 0.001))
			prev_ex = S.dirS.ex
		for e in S.out.fx:
			rec.fxCounts[e.type] = rec.fxCounts.get(e.type, 0) + 1
			# the turntable's swings and the nudge (docs/world/ring-any-angle/game-design.md sections 10, 11, 13): a swing_ or nudge event, or a cue of that kind, kept as it is sent; qa/godot/swing-rows.js reads them
			var sw_ty: String = str(e.type) if str(e.type) != "cue" else str(e.get("kind"))
			if sw_ty.begins_with("swing") or sw_ty.begins_with("nudge") or sw_ty == "arena_turn":
				rec.swings.append({"t": S.tick, "type": sw_ty, "kind": str(e.get("kind")), "src": str(e.get("source")), "text": str(e.get("text")), "amount": snappedf(float(e.get("amount")), 0.01), "dur": snappedf(float(e.get("dur")), 0.01), "actor": int(e.actor)})
			# structured twins of feed lines (QA-004): hides, finds and tier-ups come from events, not text
			if e.type == "hide_start":
				rec.hides[int(e.actor)] += 1
			elif e.type == "found":
				rec.found += 1
			elif e.type == "tier_up":
				rec.maxTier[int(e.actor)] = maxi(rec.maxTier[int(e.actor)], int(e.tier))
			# launch anywhere's cue launch_power (DirBrawl.powerCue, one at each launch while the switch is on): actor the launcher, amount the power at the send after freshness, k 1 at the full line (0.8)
			if e.type == "cue" and str(e.get("kind")) == "launch_power" and int(e.actor) >= 0 and int(e.actor) < 2:
				var pa: int = int(e.actor)
				lp_list.append([S.tick, pa, 1 if float(e.get("k")) >= 1.0 else 0])
				at_lpw.append([S.tick, pa, snappedf(float(e.get("amount")), 0.01), str(e.get("text"))])
				if int(e.target) >= 0 and int(e.target) < 2:
					last_full[int(e.target)] = 1 if float(e.get("k")) >= 1.0 else 0
				rec.pow.has = true
				rec.pow.n[pa] += 1
				if float(e.get("k")) >= 1.0:
					rec.pow.full[pa] += 1
			# one landing class per launch, by first contact (balance-targets 18): brunt (a building first), water (a skim or splash, or an impact in the sea), slide (a first ground contact carrying on for 2 bh = 150 units or more), else slam
			if e.type == "launch":
				var v0: int = int(e.actor)
				if v0 >= 0 and v0 < 2:
					var lb0: int = int(e.target)
					at_lt.append([S.tick, v0, lb0, snappedf(fs[v0].hp / maxf(1.0, fs[v0].maxhp), 0.001), (snappedf(fs[lb0].hp / maxf(1.0, fs[lb0].maxhp), 0.001) if lb0 >= 0 and lb0 < 2 else -1.0)])
				for fl in open_fl:
					if fl.v == v0 and fl.cls == "":
						fl.cls = "other"   # launched again before any contact
				var nf := {"v": v0, "stier": int(fs[int(e.target)].tier) if int(e.target) >= 0 and int(e.target) < 2 else int(fs[clampi(1 - v0, 0, 1)].tier), "by": int(e.target) if int(e.target) >= 0 and int(e.target) < 2 else clampi(1 - v0, 0, 1), "ct1": 0, "bt": [], "cls": "", "pl": false, "bn": 0, "lip": 0, "tum": false, "kc": "", "endk": "", "tumSeen": false, "n": (int(e.n) if e.get("n") != null else -1), "je": null, "x0": 0.0, "hx0": false}
				open_fl.append(nf)
				last_fl[v0] = nf
				new_fl.append(nf)
			# World's ground-contact events (docs/world/ground-contact.md section 4; G3 to G5): bounce {actor, n, surface}, land {actor, kind: skid | tumble | slam | stop, surface}, left_ground {actor, cause: lip | crest | heap | cliff | ridge | bounce}, tumble_end {actor, how: stop | recover | air}
			# The first contact's kind decides the class (a skid or tumble is a slide, a crater a slam, a bounce a bounce); a water skim also emits `bounce` with surface water, which is the water class and not a bounce.
			elif e.type == "bounce":
				var bv: int = int(e.actor)
				_contact(rec, lift, last_fl, bv, e)
				if str(e.get("surface")) == "water":
					_land(open_fl, bv, "water")
				else:
					_kind(open_fl, bv, "bounce")
					if last_fl[bv] != null:
						last_fl[bv].bn += 1
						var btier: int = int(fs[int(last_fl[bv].by)].tier)   # the sender's tier AT the contact (World's contact.gd reads him then)
						last_fl[bv].bt.append(btier)
						if int(last_fl[bv].ct1) == 0:
							last_fl[bv].ct1 = btier
			elif e.type == "land":
				var lk: String = str(e.get("kind"))
				_contact(rec, lift, last_fl, int(e.actor), e)
				if str(e.get("surface")) == "water":
					_land(open_fl, int(e.actor), "water")
				else:
					_kind(open_fl, int(e.actor), "slam" if lk == "slam" else ("stop" if lk == "stop" else "slide"))
					if last_fl[int(e.actor)] != null and int(last_fl[int(e.actor)].ct1) == 0:
						last_fl[int(e.actor)].ct1 = int(fs[int(last_fl[int(e.actor)].by)].tier)
					if last_fl[int(e.actor)] != null:
						last_fl[int(e.actor)].endk = "slam" if lk == "slam" else ("stop" if lk == "stop" else "slide")   # the journey is classed by how it ends (balance-targets 20, the landing ruling after World's build)
			elif e.type == "left_ground":
				if str(e.get("cause")) != "bounce":
					rec.lips += 1
					lift[int(e.actor)] = {"tick": int(e.tick), "cause": str(e.get("cause"))}
					if last_fl[int(e.actor)] != null:
						last_fl[int(e.actor)].lip += 1
			elif e.type == "journey_end":   # World's closing event, once per journey: end (stop, tumble, slam, wall, water, recover, capped), contacts, lips, bounces, t; n is the launch number
				var jv: int = int(e.actor)
				for fl in open_fl:
					if fl.v == jv and fl.je == null and (fl.n < 0 or int(e.n) < 0 or fl.n == int(e.n)):
						var jend: String = str(e.get("kind"))   # World writes how it ended in `kind`; `end` is another event's field (interior_end) and is "" here, which since 2026-10-18 hid every ending
						fl.je = {"end": jend, "bounces": int(_f(e, "bounces", "nb")), "len": (absf(SimWrap.sdx(fl.x0, e.x)) if fl.hx0 else 0.0), "t": _f(e, "t", "dur")}
						break
				lift[jv] = null
			elif e.type == "tumble_end":
				if str(e.get("how")) != "air" and last_fl[int(e.actor)] != null:
					last_fl[int(e.actor)].tum = true   # the journey ended from a tumble (it stopped or he recovered early)
				# balance-targets 23: a tumble is seen when the roll lasts 18 ticks or more (tumble_end.dur, from World's next window); without the field the row stays pending
				if e.get("dur") != null:
					rec.journeys.durSeen = true
					if float(e.get("dur")) >= 18.0 and last_fl[int(e.actor)] != null:
						last_fl[int(e.actor)].tumSeen = true
			elif e.type == "beam_outcome":   # step 2b (ADR 0008): the signature's outcome, decided at its fire beat; the oldest unresolved beam of this actor takes it
				for bm in rec.beams:
					if bm.out == "" and (bm.who == int(e.actor) or bm.who < 0):
						bm.out = str(e.get("kind"))
						break
			elif e.type == "building_hit":
				_land(open_fl, int(e.actor), "brunt")
			elif e.type == "skim" or e.type == "splash":
				_land(open_fl, _nearest_open(S, open_fl, e.x), "water")
			elif e.type == "crater" and e.cause == "impact":
				_land(open_fl, 1 - int(e.owner), "water" if WorldTerrain.seaAt(S, e.x) else "slam")
			elif e.type == "slide":
				var long_slide: bool = absf(e.get("x1") - e.x) >= 150.0
				_land(open_fl, 1 - int(e.owner), "slide" if long_slide else "slideShort")   # a short slide is counted as a slam (balance-targets 18); the tally keeps its count
			# knockback slides and slams (docs/world/knockback-slide.md): a slide ends in one `slide` event, a slam digs an impact crater
			if e.type == "slide":
				rec.slides.append({"len": snappedf(absf(e.get("x1") - e.x), 1.0), "w": snappedf(e.w, 0.1), "depth": snappedf(e.depth, 0.1), "energy": snappedf(e.energy, 0.1), "variant": e.variant, "owner": e.owner, "t": snappedf(S.T, 0.001)})
			elif e.type == "crater" and e.cause == "impact":
				rec.impactCraters += 1
			elif e.type == "skim":
				rec.skims += 1
			# damage by kind (blasts and signatures as shares of the match's damage) and the play events that end a gap
			if e.type == "damage" and e.amount > 0.0:
				var dk: String = str(e.get("kind"))
				if at_on and int(e.victim) >= 0 and int(e.victim) < 2:
					var dkey: String = str(int(e.victim)) + "|" + str(fs[int(e.victim)].state) + "|" + dk
					at_dv[dkey] = float(at_dv.get(dkey, 0.0)) + float(e.amount)
					var av: int = int(e.victim)
					var actx: String = "other"
					if S.tick <= int(pop_until[av]):
						actx = "pop"
					elif S.tick - int(lc_t[av]) >= 0 and S.tick - int(lc_t[av]) <= 14:
						actx = "launcher blow"
					elif S.tick - int(link_t[av]) >= 0 and S.tick - int(link_t[av]) <= 60:
						actx = "rally link"
					elif dk == "impact":
						actx = "landing (full launch)" if int(last_full[av]) == 1 else "landing (other)"
					elif dk == "beam" or dk == "blast":
						actx = "energy"
					elif str(fs[av].state) == "locked":
						actx = "brawl"
					var ackey: String = str(av) + "|" + actx
					at_dc[ackey] = float(at_dc.get(ackey, 0.0)) + float(e.amount)
				rec.dmgByKind[dk] = float(rec.dmgByKind.get(dk, 0.0)) + float(e.amount)
				if int(e.attacker) >= 0:
					last_play = S.T
			elif e.type == "shot_fire" or e.type == "launch" or e.type == "beam_outcome":
				last_play = S.T
			elif e.type == "cue":
				var cqk: String = str(e.get("kind"))
				if cqk.begins_with("taunt_start") or cqk.begins_with("charge"):
					last_play = S.T
			if e.type == "drop_start" or e.type == "drop_land" or e.type == "drop_end":   # an event type of its own (sim/core/fx.gd), not a cue
				rec.drops[str(e.type).substr(5)] = int(rec.drops.get(str(e.type).substr(5), 0)) + 1
			if e.type == "building_hit" or e.type == "lodge" or e.type == "floor_hit":   # World's brunt events by outcome (wall, crack, pass ...): counts, the building's damage and the launch speed fraction
				var bo: String = e.type if e.type != "building_hit" else str(e.get("outcome"))
				if bo == "wall":   # a wall slam is World's building_hit with outcome "wall" (the face held him); landingsAll.wall is the terrain-wall journey end and files a building slam as "brunt"
					rec["wallSlams"] = int(rec.get("wallSlams", 0)) + 1
					rec["wallSlamsBy"] = rec.get("wallSlamsBy", [0, 0])
					var wb: int = int(e.get("actor"))
					if wb >= 0 and wb < 2:
						rec["wallSlamsBy"][wb] = int(rec["wallSlamsBy"][wb]) + 1
				var bh: Dictionary = rec.bh.get(bo, {"n": 0, "amount": 0.0, "spd": 0.0})
				bh.n = int(bh.n) + 1
				if e.type == "building_hit":
					bh.amount = float(bh.amount) + float(e.get("amount"))
					bh.spd = float(bh.spd) + float(e.get("spd"))
				rec.bh[bo] = bh
			if e.type == "launch":
				ex_launch = true
			elif e.type == "exchange_end":   # slice 3: one per exchange, kind continue | knockback | launch; a "continue" also covers an exchange that never reached a launch decision, so the decision itself is read from launch_plan
				ex_end_ev = str(e.get("kind"))
				ex_end_evs[ex_end_ev] = ex_end_evs.get(ex_end_ev, 0) + 1
			elif e.type == "flow":   # slice 3: the fighter's flow count is now n (a timed press adds 1 up to 5; an off-beat press or 90 idle ticks resets it)
				var fa_: int = int(e.actor)
				if fa_ >= 0 and fa_ < 2:
					rec.flowMax[fa_] = maxi(int(rec.flowMax[fa_]), int(e.n))
					if int(e.n) == 3:
						rec.flowTo3[fa_] += 1
			elif e.type == "launch_plan":   # agency slice 1: the launch decision names its ending: KNOCK BACK (a heavy that was not earned), STAY (a light: the brawl goes on), else a launch; a chain's last decision wins
				var lpc: String = str(e.get("chosen"))
				ex_end_kind = "knockback" if lpc == "KNOCK BACK" else ("continue" if lpc == "STAY" else "launch")
				ex_decided = true
			if e.type == "cue":   # the director's cues by kind: perfect_block, dodge_cancel, burst (step 3)
				var cq: String = str(e.get("kind"))
				rec.cues[cq] = rec.cues.get(cq, 0) + 1
				if cq == "launcher_open" and int(e.actor) >= 0 and int(e.actor) < 2:
					at_open[int(e.actor)] = str(e.get("text"))
				elif cq == "launcher_close" and str(e.get("text")) == "used" and int(e.actor) >= 0 and int(e.actor) < 2:
					at_lc.append([S.tick, int(e.actor), at_open[int(e.actor)], snappedf(fs[1 - int(e.actor)].hp / maxf(1.0, fs[1 - int(e.actor)].maxhp), 0.001)])
					lc_t[1 - int(e.actor)] = S.tick
				elif cq == "pop":
					at_pops.append([S.tick, int(e.target), str(e.get("text")), (snappedf(fs[int(e.actor)].hp / maxf(1.0, fs[int(e.actor)].maxhp), 0.001) if int(e.actor) >= 0 and int(e.actor) < 2 else -1.0)])
					if int(e.actor) >= 0 and int(e.actor) < 2 and str(e.get("text")) != "land" and str(e.get("text")) != "tech" and str(e.get("text")) != "burst":
						pop_until[int(e.actor)] = int(e.n)
				if cq == "daze" or cq == "sell" or cq == "rally_link" or cq == "rally_turn" or cq == "rally_tech" or cq == "rally_end":   # the rally's cues (Encounter's park docs/director/pending/rally): a build without it sends none
					var rtx: String = str(e.get("text"))
					rec.rally.has = true
					if cq == "daze" and rtx == "start":
						rec.rally.dazes += 1
						var dsrc: String = str(e.get("source"))
						rec.rally.dazeSrc[dsrc] = int(rec.rally.dazeSrc.get(dsrc, 0)) + 1
					elif cq == "sell":
						rec.rally.sells += 1
						rec.rally.sellKinds[rtx] = int(rec.rally.sellKinds.get(rtx, 0)) + 1
					elif cq == "rally_turn":
						rl_turn_t = S.tick
					elif cq == "rally_link":
						if rtx == "send":
							if S.tick - rl_turn_t > 3:   # an opening send (a turn's send, a tick after the turn cue, continues the rally)
								rec.rally.opens += 1
								rl_cur = []
								rl_auto = false
						else:
							var rsrc: String = str(e.get("source"))   # GD 23d item 17: an own link is its own kind, carried in the cue's source; else the base kind (the text)
							rl_cur.append(rsrc if rsrc != "" and rsrc != "<null>" else rtx)
							rl_ticks.append(S.tick)
							if int(e.target) >= 0 and int(e.target) < 2:
								link_t[int(e.target)] = S.tick
								at_link.append([S.tick, int(e.target)])
					elif cq == "rally_tech":
						rec.rally.techs += 1
						if _ei(e, "k") == 1:
							rec.rally.autoTechs += 1
							rl_auto = true
					elif cq == "rally_end":
						if rtx == "turned":   # not a rally end: it goes on in the other's hands (the next send, with the rally_turn cue before it). The hand's links and time are carried to the final end
							rl_all_n += _ei(e, "n")
							rl_all_dur += _ei(e, "dur")
						else:
							rec.rally.ends.append([_ei(e, "n"), _ei(e, "k"), _ei(e, "dur") + rl_all_dur, rtx, rl_auto, _ei(e, "n") + rl_all_n])   # last hands' links, turns, live ticks of all hands, why it ended, whether a tech by itself came, links of all hands
							rl_all_n = 0
							rl_all_dur = 0
						rec.rally.seqs.append(rl_cur.duplicate())
						rl_cur = []
						rl_auto = false
				if cq == "perfect_block" or cq == "windup" or cq == "miss" or cq == "launcher_open" or cq == "launcher_close" or cq == "energy_reach" or cq == "energy_land" or cq == "burst" or cq == "recoil" or cq == "chase" or cq == "wall_kick" or cq == "counter_rush" or cq == "calm_turn":   # Game Design's rows by strength and kind: the cue's text says which (Encounter's names, brawl-plan.md section 10.3)
					var cqt: String = cq + ":" + str(e.get("text"))
					if cq == "windup" and str(e.get("text")) == "start" and _ei(e, "k") == 1:
						cqt = "windup:opening"   # a B thrown in an opening (the launcher) is not a wind-up the AI chose
					rec.cueText[cqt] = int(rec.cueText.get(cqt, 0)) + 1
				# the brawl's events (docs/director/brawl-b1.md section 4), compact: a brawl is one exchange, so the rows counted per exchange are re-based on these
				if cq == "brawl_end":
					var bw: String = str(e.get("text"))
					rec.brawl.ends[bw] = int(rec.brawl.ends.get(bw, 0)) + 1
					rec.brawl.lens.append(int(e.get("amount")))                       # live ticks
					rec.brawl.nblows.append(int(e.get("x")) + int(e.get("y")))        # blows the starter and the rival threw
				elif cq == "double_hit":
					rec.doubleHits += 1
					dpend.append({"t": S.tick, "dur": int(_ei(e, "dur")), "land": int(_ei(e, "n")), "dmg": [0.0, 0.0], "x0": [fs[0].x, fs[1].x], "sep0": snappedf(absf(SimWrap.sdx(fs[0].x, fs[1].x)) / 75.0, 0.01), "done": false})
				elif cq == "blow":
					var bk: String = str(e.get("text"))
					rec.brawl.blows[bk] = int(rec.brawl.blows.get(bk, 0)) + 1
					if str(e.get("source")) == "zip":
						rec.brawl.zipBlows += 1
				elif cq == "stagger":
					var sk: String = str(e.get("text"))
					var sks: String = str(e.get("source"))
					if sks != "" and sks != "<null>" and sks != "null":   # a perfect block's stagger carries the strength it turned (brawl-plan.md section 10.3)
						rec.cueText["pbstrength:" + sks] = int(rec.cueText.get("pbstrength:" + sks, 0)) + 1
					rec.brawl.staggers[sk] = int(rec.brawl.staggers.get(sk, 0)) + 1
				elif cq == "trade_break":
					rec.brawl.tradeBreaks += 1
				if cq == "zip_light" or cq == "zip_heavy" or cq == "zip_big":
					var za: int = int(e.actor)
					if za >= 0 and za < 2:
						var zr = fs[1 - za]
						var dxz: float = SimWrap.sdx(fs[za].x, zr.x)
						var dyz: float = zr.y - fs[za].y
						rec.zips.append({"a": za, "t": S.tick, "kind": "light" if cq == "zip_light" else ("heavy" if cq == "zip_heavy" else "big"), "tell": int(_ei(e, "amount")), "in": int(_ei(e, "n")), "dur": int(_ei(e, "dur")), "rinP": int(_ei(e, "x")), "routP": int(_ei(e, "y")), "rin": -1, "rout": -1, "reading": -1,
							"d0": snappedf(sqrt(dxz * dxz + dyz * dyz) / 75.0, 0.01), "price": snappedf(float(prev_ki[za]) - float(fs[za].ki), 0.01),
							"dmg": 0.0, "guard": 0, "out": "", "outN": -1, "exitBh": -1.0, "wayBh": -1.0, "inside": false, "end": "", "endTicks": -1})
						zopen[za] = rec.zips.size() - 1
						# a flight strike (flightStrikes, zip.gd) shares these cue names with the old LT zip: its start cue names the button as the source, its text the path, k the chain link
						var zsrc: String = str(e.get("source"))
						if zsrc == "x" or zsrc == "y" or zsrc == "b":
							var zn = rec.zips[zopen[za]]
							zn["fs"] = true
							zn["btn"] = zsrc
							zn["path"] = str(e.get("text"))
							zn["link"] = int(_ei(e, "k"))
							zn["mi"] = 0.0   # the farthest he moved in one tick, in body heights: on the way in, then on the way out
							zn["mo"] = 0.0
				elif cq == "zip_out":
					var zo: int = int(e.actor)
					if zopen.has(zo):
						var zz = rec.zips[zopen[zo]]
						zz.out = str(e.get("text"))
						zz.outN = int(_ei(e, "n"))
						zz.rin = int(_ei(e, "amount"))   # zip_out: the ticks in reach before the blow, the ticks he stays after it, the reading (0 speed, 1 tech, 2 held)
						zz.rout = int(_ei(e, "dur"))
						zz.reading = int(_ei(e, "k"))
						var ex_x: float = float(e.get("x"))
						var ex_y: float = float(e.get("y"))
						var zrv = fs[1 - zo]
						var edx: float = SimWrap.sdx(zrv.x, ex_x)
						var edy: float = ex_y - zrv.y
						zz.exitBh = snappedf(sqrt(edx * edx + edy * edy) / 75.0, 0.01)
						var wdx: float = SimWrap.sdx(fs[zo].x, ex_x)
						var wdy: float = ex_y - fs[zo].y
						zz.wayBh = snappedf(sqrt(wdx * wdx + wdy * wdy) / 75.0, 0.01)
						if can_block:
							zz.inside = bool(wsb.call("blockedAt", S, ex_x, ex_y, 0.0, 0.0))   # inside the ground or a building (no margin)
				elif cq == "zip_end":
					var ze: int = int(e.actor)
					if zopen.has(ze):
						var zq = rec.zips[zopen[ze]]
						zq.end = str(e.get("text"))
						zq.endTicks = S.tick - int(zq.t)
						if zq.has("fs") and zq.end == "done":   # where a finished flight strike leaves him: his middle (half a body height up) at his own depth
							zq["inBox"] = _in_box(S, fs[ze].x, fs[ze].y + 37.5, float(fs[ze].z))
						zclosed[ze] = zopen[ze]
						zopen.erase(ze)
				elif cq == "brawl_start":
					var bst: String = str(e.get("text"))
					rec.zipBrawlTexts[bst] = int(rec.zipBrawlTexts.get(bst, 0)) + 1
					if (zopen.has(int(e.actor)) or zopen.has(int(e.target))) and bst != "caught" and bst != "countered":
						rec.zipBrawlViol += 1   # a zip never starts an exchange unless the zipper is caught or countered
				elif cq == "drop_start" or cq == "drop_land" or cq == "drop_end":
					rec.drops[cq.substr(5)] = int(rec.drops.get(cq.substr(5), 0)) + 1
			# reach (Encounter's contact slice): every damaging strike of a light or heavy melee exchange (a light, a heavy or a guarded hit; signatures and their guarded hits are beams, not strikes) is measured from the attacker to the victim at the damage event: the horizontal distance must stay within 68 units, and a height difference beyond 68 is allowed only on sloped ground
			var rex = S.dirS.ex
			if e.type == "damage" and e.number and e.amount > 0.0 and rex != null and str(rex.tag).begins_with("BURIED") and (str(rex.kind) == "light" or str(rex.kind) == "heavy"):
				rec.reach.buried += 1   # the buried fighter's free follow-up dives into the crater from above: its height difference is the rule, so it is counted apart (agency pass 14, section 5)
			elif e.type == "damage" and e.number and e.amount > 0.0 and rex != null and (str(rex.kind) == "light" or str(rex.kind) == "heavy") and (str(e.get("kind")) == "light" or str(e.get("kind")) == "heavy" or str(e.get("kind")) == "guard") and int(e.attacker) >= 0 and int(e.attacker) < 2 and int(e.victim) >= 0 and int(e.victim) < 2:
				var fa = fs[int(e.attacker)]
				var fv = fs[int(e.victim)]
				var rdx: float = absf(SimWrap.sdx(fa.x, fv.x))
				var rdy: float = absf(fa.y - fv.y)
				rec.reach.n += 1
				rec.reach.maxD = maxf(rec.reach.maxD, rdx)
				rec.reach.maxDy = maxf(rec.reach.maxDy, rdy)
				if rdx > 68.0:
					rec.reach.far += 1
				# Two height splits are by rule and counted apart: a grapple throw deals its blow while the two are level and moves the body on the same tick (Encounter, qa-faults-2026-12-03.md),
				# and a flight strike over or under hits from above or below its rival (playable-build.md section 1).
				var thrown: bool = rdy > 68.0 and S.out.fx.any(func(q): return q.type == "cue" and str(q.kind) == "grapple_end" and (str(q.text) == "thrown_up" or str(q.text) == "thrown_down" or str(q.text) == "reversal"))
				var arc: bool = rdy > 68.0 and zopen.has(int(e.attacker)) and str(rec.zips[zopen[int(e.attacker)]].get("path", "")) in ["over", "under"]
				if thrown or arc:
					var why: String = "thrown" if thrown else "arc"
					rec.reach[why] = int(rec.reach.get(why, 0)) + 1
				elif rdy > 68.0:
					rec.reach.tall += 1
					var gx: float = fv.x
					var slope: float = absf(WorldTerrain.groundY(S, gx + 40.0) - WorldTerrain.groundY(S, gx - 40.0)) / 80.0
					var gdiff: float = absf(WorldTerrain.groundY(S, fa.x) - WorldTerrain.groundY(S, fv.x))
					if slope <= 0.15 and gdiff < rdy * 0.5:   # on flat ground at the victim and no step in the ground between the two (a shore or a ledge between them explains the height)
						rec.reach.tallFlat += 1
						# for World and Encounter: the tick, the heights of both fighters and of the ground under each, and both states
						rec.reachFlat.append({"tick": S.tick, "t": snappedf(S.T, 0.01), "dy": snappedf(rdy, 0.1), "dx": snappedf(rdx, 0.1), "attY": snappedf(fa.y, 0.1), "vicY": snappedf(fv.y, 0.1), "attGround": snappedf(WorldTerrain.groundY(S, fa.x), 0.1), "vicGround": snappedf(WorldTerrain.groundY(S, fv.x), 0.1), "attState": str(fa.state), "vicState": str(fv.state), "kind": str(e.get("kind")), "exTag": str(rex.tag), "slope": snappedf(slope, 0.001)})
			# Game Design's pitch measures: heavies that landed (a heavy blow dealing damage; a guarded one is kind guard and does not count) and heavy clashes won (a decisive exchange of kind clash), by the fighter who dealt or won it
			if e.type == "damage" and str(e.get("kind")) == "heavy" and e.number and e.amount > 0.0 and int(e.attacker) >= 0 and int(e.attacker) < 2:
				rec.heavyLanded[int(e.attacker)] += 1
			elif e.type == "decisive" and str(e.get("kind")) == "clash" and int(e.winner) >= 0 and int(e.winner) < 2:
				rec.heavyClashWins[int(e.winner)] += 1
			if e.type == "damage" and e.number and e.amount > 0.0 and zopen.has(int(e.attacker)):
				var zdm = rec.zips[zopen[int(e.attacker)]]
				if str(e.get("kind")) == "guard":
					zdm.guard += 1   # a blocked zip blow
				else:
					zdm.dmg += e.amount
			if e.type == "damage" and e.number and e.amount > 0.0 and int(e.victim) >= 0 and int(e.victim) < 2:
				for dp in dpend:
					if S.tick >= int(dp.land) and S.tick <= int(dp.land) + 1:
						dp.dmg[int(e.victim)] += e.amount
			if e.type == "damage" and e.region != "":
				rec.dmgByRegion[e.region] = rec.dmgByRegion.get(e.region, 0.0) + e.amount
				if int(e.victim) >= 0 and int(e.victim) < 2:
					rec.dmgVictim[int(e.victim)] += e.amount   # damage taken by each fighter: the rate k scales (blows, volleys, clash chip, impacts that hit a region)
			if _keep(e.type):
				var d := {"type": e.type, "t": snappedf(S.T, 0.001)}
				for k in KEEP_FIELDS:
					var v = e.get(k)
					if v != null and not (v is String and v == "") and not (v is float and v == 0.0 and not (k in INDEX_FIELDS)):
						d[k] = v
				rec.events.append(d)
		for i in range(2):
			if ended[i]:
				ended[i] = false
				var fe = fs[i]
				for fl in open_fl:
					if fl.v == i and fl.cls == "":
						# the flight ended with no named contact: a hit too weak to slam or slide (350 units a second or less) is a stop, in the sea water; a flight that ends in the air was caught by the follow-up
						if fe.y <= 0.0 and WorldTerrain.seaAt(S, fe.x):
							_land(open_fl, i, "water")
						elif fe.y <= WorldTerrain.groundY(S, fe.x) + 5.0:
							_land(open_fl, i, "stop")   # a weak landing (350 or slower): no slam, no slide
						else:
							_land(open_fl, i, "caught")   # still in the air when the flight ended: the follow-up caught him (balance-targets 19)
		if S.game.ko == null:
			max_gap = maxf(max_gap, S.T - last_play)
		if closing:
			closing = false
			if closing_kind == "light" or closing_kind == "heavy":   # melee exchanges only (a signature is a beam set piece)
				var ek: String = ex_end_kind if ex_end_kind != "" else ("launch" if ex_launch else "other")   # without the events a launch is the only ending that can be told apart
				if ex_end_ev == "knockback" or ex_end_ev == "launch":
					ek = ex_end_ev   # the director's own ending wins when it names a knock-back or a launch
				elif not ex_decided and ex_end_ev == "continue":
					ek = "other"      # a "continue" with no launch decision: the string never reached a launch beat
				rec.exEnds[ek] = rec.exEnds.get(ek, 0) + 1
			ex_launch = false
			ex_end_kind = ""
			ex_end_ev = ""
			ex_decided = false
		var fr = S.get("frontsInFrame")   # hazard fronts inside the camera framing, once living destruction lands; null before
		if fr != null:
			rec.fronts = maxi(rec.fronts, int(fr))
		S.out.fx.clear()
		var pl_before: int = 0
		for n_ in rec.launches.values():
			pl_before += int(n_)
		for l in S.out.feed:
			parse(rec, l.tag, l.sub, slot)
		var pl_after: int = 0
		for n_ in rec.launches.values():
			pl_after += int(n_)
		if pl_after > pl_before and not new_fl.is_empty():
			new_fl[new_fl.size() - 1].pl = true   # the planner launch: its LAUNCH line is in the same tick as its launch event (the last one if a scripted launch follows in the tick)
		new_fl.clear()
		for l in S.out.feed:   # the zip's own price, as the director prints it ("... bh; 20 ki; a tell of ..."): exact, where the ki a tick later is shared with the regeneration and every gain
			var ft: String = str(l.tag)
			if ft.ends_with(" ZIP STRIKE") or ft.ends_with(" ZIP HEAVY"):
				var fa: int = 0 if ft.begins_with(str(fs[0].name)) else 1
				var fzi: int = int(zopen[fa]) if zopen.has(fa) else int(zclosed.get(fa, -1))   # a zip that ended in its first tick is already closed, and keeps its price
				if fzi >= 0:
					var fparts: PackedStringArray = str(l.sub).split(";")
					if fparts.size() >= 2:
						rec.zips[fzi]["feedKi"] = float(fparts[1].strip_edges().replace(" ki", ""))
		for l in S.out.feed:   # the flight strike's line: "<name> FLIGHT STRIKE", "<path>, <button>[, link n]; <d> bh; <price> ki; a tell of <n> ticks" (the distance and the price rounded)
			for fi in range(2):
				if str(l.tag) != str(fs[fi].name) + " FLIGHT STRIKE":
					continue
				var fzj: int = int(zopen[fi]) if zopen.has(fi) else int(zclosed.get(fi, -1))
				var fp: PackedStringArray = str(l.sub).split(";")
				if fzj >= 0 and fp.size() >= 4:
					rec.zips[fzj]["feedBh"] = float(fp[1].strip_edges().replace(" bh", ""))
					rec.zips[fzj]["feedKi"] = float(fp[2].strip_edges().replace(" ki", ""))
		zclosed.clear()
		S.out.feed.clear()
		for dp in dpend:
			if not bool(dp.done) and S.tick >= int(dp.land) + 30:
				dp.done = true
				rec.doubles.append({"t": dp.t, "dur": dp.dur, "land": dp.land, "dmgA": snappedf(dp.dmg[0], 0.1), "dmgB": snappedf(dp.dmg[1], 0.1), "sep0": dp.sep0, "sep30": snappedf(absf(SimWrap.sdx(fs[0].x, fs[1].x)) / 75.0, 0.01)})
		dpend = dpend.filter(func(d): return not bool(d.done))
		for zi in range(2):
			var dkz: float = float(prev_ki[zi]) - float(fs[zi].ki)
			if dkz > 0.0:
				rec.kiSpent[zi] += dkz   # ki spent, a tick at a time (the regeneration in the same tick hides a little of it)
			prev_ki[zi] = fs[zi].ki
			if zopen.has(zi) and rec.zips[zopen[zi]].has("mi"):
				var zm = rec.zips[zopen[zi]]
				var pp: Array = rec["_pp"]
				var mdx: float = SimWrap.sdx(float(pp[zi * 2]), fs[zi].x)
				var mdy: float = fs[zi].y - float(pp[zi * 2 + 1])
				var mkey: String = "mi" if str(zm.out) == "" else "mo"
				zm[mkey] = maxf(float(zm[mkey]), snappedf(sqrt(mdx * mdx + mdy * mdy) / 75.0, 0.01))
		if rec.bad != "":
			break
	rec.ticks = ticks
	rec.timeout = S.game.ko == null
	rec.wallCapped = walled
	if rec.koAt < 0.0:
		rec.koAt = S.T
	rec.civPct = S.world.casualties / S.world.pop0 * 100.0
	rec.pop0 = S.world.pop0
	# the people in the places the fight reached (World's WorldCollateral.placesReached, Legal's RL-244 and RL-245): a pure read at the end of the match; absent on a build without it
	var prc := Callable(WorldCollateral, "placesReached")
	if prc.is_valid():
		var pr: Dictionary = prc.call(S)
		var fpd: Dictionary = WorldField.data().get("plans", {})
		rec.farPeople = bool(fpd.get("farPeople", false))
		rec.reachedPop = float(pr.get("pop", 0.0))
		rec.reachedLost = float(pr.get("lost", 0.0))
		rec.reachedPct = rec.reachedLost / maxf(rec.reachedPop, 1.0) * 100.0
		rec.wholePop = float(pr.get("whole", 0.0))
		rec.wholeLost = float(pr.get("wholeLost", 0.0))
		var prp: Array = pr.get("places", [])
		rec.nPlaces = prp.size()
		var nfar := 0
		var nreached := 0
		for pl in prp:
			if bool(pl.get("far", false)):
				nfar += 1
			if bool(pl.get("reached", false)):
				nreached += 1
		rec.nFarPlaces = nfar
		rec.nReachedPlaces = nreached
	if not ring.is_empty():
		rec.ring = ring
	var ph := {"places": place_seen.size(), "n": 0, "falls": [0, 0, 0, 0], "outside": 0}   # buildings in the places reached, and those fallen there by tier; falls elsewhere apart
	var place_n := {}   # buildings by reached place
	for pbi in range(S.buildings.size()):
		if place_seen.has(int(S.buildings[pbi].place)):
			ph.n += 1
			place_n[int(S.buildings[pbi].place)] = int(place_n.get(int(S.buildings[pbi].place), 0)) + 1
	ph["worstLowOld"] = 0.0   # the old count: the fall event's tier, the places a fighter came within reach of
	ph["worstLow"] = 0.0   # the one settlement that lost the largest share of its buildings at tiers 1 and 2 (the count above); settlements under 10 buildings left out
	var nring_p: int = S.bFirst if S.bFirst > 0 else S.buildings.size()   # the first ring's buildings (places everywhere: S.bFirst)
	var pl_n := {}   # buildings by place; the places reached: the first ring's, and a far place once a fighter came within reach
	var pl_ring := {}
	for pbi3 in range(S.buildings.size()):
		var pid3: int = int(S.buildings[pbi3].place)
		pl_n[pid3] = int(pl_n.get(pid3, 0)) + 1
		if pbi3 < nring_p:
			pl_ring[pid3] = true
	for wid in pl_n:
		if int(pl_n[wid]) < 10:
			continue
		if place_seen.has(wid):
			var wf: Array = place_falls.get(wid, [0, 0, 0, 0])
			ph.worstLowOld = maxf(float(ph.worstLowOld), float(int(wf[0]) + int(wf[1])) / float(pl_n[wid]))
		if place_seen.has(wid) or pl_ring.has(wid):
			ph.worstLow = maxf(float(ph.worstLow), float(int(pl_low.get(wid, 0))) / float(pl_n[wid]))
	for pid in place_falls:
		for k in range(4):
			if place_seen.has(pid):
				ph.falls[k] += place_falls[pid][k]
			else:
				ph.outside += place_falls[pid][k]
	rec.placesHit = ph
	rec.structs = S.world.structuresLost
	rec["visited"] = visited.size()
	rec.nStructs = S.buildings.size()
	var rows := {}
	for b in S.buildings:
		var row = b.get("row")
		var key: String = "1" if row == null else str(int(row))
		var r: Dictionary = rows.get(key, {"n": 0, "lost": 0})
		r.n += 1
		if not b.alive:
			r.lost += 1
		rows[key] = r
	rec.rows = rows
	# The wrecked stat for World's staged destruction: buildings at stage 3 (a shell) or 4 (gone) at the KO, by row. WorldStructures.stage(b)
	# lands with World's stages slice; until it exists the record carries -1 and the rows stay pending.
	rec.wrecked = -1
	rec.wreckedRows = {}
	var ws = load("res://sim/world/structures.gd")
	var has_stage: bool = false
	if ws != null:
		for mth in ws.get_script_method_list():
			if String(mth.name) == "stage":
				has_stage = true
	if has_stage:
		var wr: int = 0
		var wrows := {}
		for b in S.buildings:
			var wrow = b.get("row")
			var wkey: String = "1" if wrow == null else str(int(wrow))
			var wd: Dictionary = wrows.get(wkey, {"n": 0, "wrecked": 0})
			wd.n += 1
			if int(ws.call("stage", b)) >= 3:
				wd.wrecked += 1
				wr += 1
			wrows[wkey] = wd
		rec.wrecked = wr
		rec.wreckedRows = wrows
	rec.craters = S.world.craters
	if fs[0].get("breathWear") != null:
		rec.breathWear = float(fs[0].breathWear + fs[1].breathWear) / SimWounds.WEAR_SCALE   # S4: wear recovered by second breath
	rec.wear = [fs[0].get("wear"), fs[1].get("wear")]   # [head, core, arms, legs] in WEAR_SCALE units at the end (Wounds S1); null before
	rec.stage = [fs[0].get("stage"), fs[1].get("stage")]
	rec.menace = [fs[0].menace, fs[1].menace]
	rec.anguish = [fs[0].anguish, fs[1].anguish]
	if at_on:
		rec["at"] = {"dv": at_dv, "lt": at_lt, "lpw": at_lpw, "lc": at_lc, "pops": at_pops, "ko": at_ko, "dc": at_dc, "link": at_link, "ticks": S.tick, "maxhp": [fs[0].maxhp, fs[1].maxhp]}
	rec.pow["fullOpen"] = [0, 0]   # full launches that are not a rally link's send: a rally counts once, by its opening send (rulings-2026-10-26 item 11)
	for lp in lp_list:
		if int(lp[2]) == 1:
			var is_link: bool = false
			for lt in rl_ticks:
				if absi(int(lt) - int(lp[0])) <= 3:
					is_link = true
					break
			if not is_link:
				rec.pow.fullOpen[int(lp[1])] += 1
	for pr in flight_nf:
		pr[0]["brunt"] = pr[1] != null and str(pr[1].cls) == "brunt"
	for fl in open_fl:
		var c: String = "other" if fl.cls == "" else String(fl.cls)   # a launch that never made contact (KO or the cap first) is "other"
		if fl.kc != "" and (fl.cls == "" or fl.cls == "slide" or fl.cls == "slam" or fl.cls == "slideShort"):
			c = String(fl.kc)   # World's events name the first contact: the kind rule replaces the 2 bh distance test
			if fl.pl:
				rec.firstContact[c] = rec.firstContact.get(c, 0) + 1
			# the journey is classed by how it ends: a bounce that ends in a skid, a tumble or a stop is a halt (a slide); one that ends in a crater is a slam
			if fl.endk != "":
				c = "slide" if (fl.endk == "stop" and fl.bn > 0) else String(fl.endk)
			elif c == "bounce":
				c = "slide"
		if fl.je != null and fl.cls != "brunt":   # World's closing event names how the journey ended, whatever the first contact was
			var jc: String = str(fl.je.end)
			c = "slam" if jc == "slam" else ("water" if jc == "water" else ("wall" if jc == "wall" else "slide"))   # stop, tumble, recover and capped are all a halt
			if fl.pl:
				rec.journeys.jn += 1
				if jc == "capped":
					rec.journeys.capped += 1
				if float(fl.je.len) > 4000.0:
					rec.journeys.long += 1
				if jc == "tumble":
					rec.journeys.tumbledEnd += 1
				if jc == "stop" or jc == "tumble" or jc == "recover" or jc == "capped":
					rec.journeys.halted += 1   # the journeys the seen-tumble share is taken over
					if fl.tumSeen:
						rec.journeys.tumbleSeen += 1
				if int(fl.je.bounces) > 0:
					rec.journeys.jbounced += 1
					rec.journeys.jbounces += int(fl.je.bounces)
		_bounce5c(rec, fl, c)
		if c == "slideShort":
			c = "slam"
			rec.slideShort += 1
			if fl.pl:
				rec.slideShortPl += 1
		rec.landingsAll[c] += 1
		if fl.pl:
			rec.landings[c] += 1
			if fl.bn > 0:
				rec.journeys.anyBounce += 1   # launches with at least one bounce, whatever the journey's ending
			if c == "slide" or c == "slam" or c == "bounce":   # a journey: a launch that reached the ground
				rec.journeys.n += 1
				rec.journeys.bounces += fl.bn
				rec.journeys.lips += fl.lip
				if fl.bn > 0:
					rec.journeys.bounced += 1
				if fl.tum:
					rec.journeys.tumbled += 1
	rec.exEndEvents = ex_end_evs
	rec.maxPlayGap = snappedf(max_gap, 0.01)
	rec.hash = SimHash.stateHash(S).gameplay
	SimCore.dispose(S)
	return rec


## The first contact of the oldest open launch of victim v (balance-targets 18): one class per launch.
## The 5c rows Game Design re-set (docs/design/wave1-balance-read.md section 7 item 7). Two groupings:
##   "ct", by the sender's tier AT GROUND CONTACT (a fighter who tiers up mid-flight lands with his new power): the first ground contact's tier, or the tier at launch when the launch never touched
##   the ground. The cap rows, 5c.bounced and the landing mix by tier (the slam tier row) read these. "over": a ground bounce (any surface but water) whose number in the journey passes contact.json settle.perTier at the tier of that contact.
##   "tier", by the sender's tier at launch: how journeys ended.
func _bounce5c(rec: Dictionary, fl: Dictionary, c: String) -> void:
	if not rec.has("bounce5c"):
		var cap: Array = []
		var f := FileAccess.open("res://data/biomes/contact.json", FileAccess.READ)
		if f != null:
			var j = JSON.parse_string(f.get_as_text())
			if j is Dictionary and j.get("settle") is Dictionary:
				cap = j.settle.get("perTier", [])
		rec["bounce5c"] = {"cap": cap, "tier": {}, "ct": {}}
	var ct: String = str(clampi(int(fl.ct1) if int(fl.ct1) > 0 else int(fl.get("stier", 1)), 1, 4))
	if not rec.bounce5c.ct.has(ct):
		rec.bounce5c.ct[ct] = {"launches": 0, "contact": 0, "over": 0, "first": {}, "pl": 0, "bounced": 0, "land": {}}
	var k: Dictionary = rec.bounce5c.ct[ct]
	k.launches += 1
	if str(fl.kc) != "":
		k.contact += 1
		k.first[fl.kc] = int(k.first.get(fl.kc, 0)) + 1
	var n: int = 0
	var over: bool = false
	for bt in fl.bt:
		n += 1
		var t_: int = clampi(int(bt), 1, 4)
		if rec.bounce5c.cap.size() >= t_ and n > int(rec.bounce5c.cap[t_ - 1]):
			over = true
	if over:
		k.over += 1
	if fl.pl:
		k.pl += 1
		if int(fl.bn) > 0:
			k.bounced += 1
		var lc: String = "slide" if c == "slideShort" else c   # the landing class as the mix counts it (a short slide is a slide)
		k.land[lc] = int(k.land.get(lc, 0)) + 1
	var key: String = str(clampi(int(fl.get("stier", 1)), 1, 4))
	if not rec.bounce5c.tier.has(key):
		rec.bounce5c.tier[key] = {"launches": 0, "end": {}}
	var e: Dictionary = rec.bounce5c.tier[key]
	e.launches += 1
	if fl.je != null:
		e.end[str(fl.je.end)] = int(e.end.get(str(fl.je.end), 0)) + 1


## An event field as an int, 0 when the build's event has no such field.
func _ei(e, k: String) -> int:
	var v = e.get(k)
	return int(v) if v != null else 0


func _land(open_fl: Array, v: int, cls: String) -> void:
	for fl in open_fl:
		if fl.v == v and fl.cls == "":
			fl.cls = cls
			return


## A numeric event field under either of two names (World's doc and the EP's note differ: bounces or nb, t or dur), 0 when neither exists.
func _f(e, a: String, b: String) -> float:
	var v = e.get(a)
	if v == null:
		v = e.get(b)
	return float(v) if v != null else 0.0


## A contact (bounce or land) of fighter v's journey: the flight off terrain before it counts as seen if it lasted 10 ticks, and the first contact's x starts the journey's distance.
func _contact(rec: Dictionary, lift: Array, last_fl: Array, v: int, e) -> void:
	if lift[v] != null:
		if int(e.tick) - int(lift[v].tick) >= 10:
			rec.liftsSeen[str(lift[v].cause)] = rec.liftsSeen.get(str(lift[v].cause), 0) + 1
		lift[v] = null
	var fl = last_fl[v]
	if fl != null and not fl.hx0:
		fl.hx0 = true
		fl.x0 = float(e.x)


## The first ground contact's kind from World's events: kept apart from the class the older events gave (crater, slide), which it overrides for a ground class.
func _kind(open_fl: Array, v: int, cls: String) -> void:
	for fl in open_fl:
		if fl.v == v and fl.kc == "" and (fl.cls == "" or fl.cls == "slide" or fl.cls == "slam" or fl.cls == "slideShort"):
			fl.kc = cls
			return


## The victim whose open launch is nearest a water event (a skim or splash carries no actor).
func _nearest_open(S, open_fl: Array, x: float) -> int:
	var best: int = -1
	var bd: float = 1.0e30
	for fl in open_fl:
		if fl.cls == "":
			var d: float = absf(SimWrap.sdx(S.fighters[fl.v].x, x))
			if d < bd:
				bd = d
				best = fl.v
	return best


func _keep(t: String) -> bool:
	for p in KEEP_PREFIXES:
		if t.begins_with(p):
			return true
	return false


# The strict test (Encounter, docs/director/qa-faults-2026-12-03.md): the point is inside a standing building's own box, footprint, depth and height, at the depth given. World's
# blockedAt counts any building within a blast's reach in depth, so it also names a building in the next lane.
func _in_box(S, x: float, y: float, z: float) -> bool:
	for bi in WorldStructures.near(S, x, 0.0):
		var b = S.buildings[bi]
		if not b.alive:
			continue
		SimBox.local(b, x, z)
		if absf(SimBox.u) > b.w * 0.5 or absf(SimBox.v) > b.d * 0.5:
			continue
		var gy: float = WorldStructures.baseY(S, b)
		if y >= gy and y <= gy + WorldStructures.curH(b):
			return true
	return false


func parse(rec: Dictionary, tag: String, sub: String, slot: Dictionary) -> void:
	var m := re_atk.search(tag)
	if m:
		var kind: String = m.get_string(2).to_lower()
		rec.attacks[kind] += 1
		if sub.ends_with("(ambush)"):
			rec.ambush += 1
		if kind == "sig":
			var b := re_beam.search(sub)
			if b:
				rec.beams.append({"bio": b.get_string(2), "variant": b.get_string(3), "out": b.get_string(4), "ds": m.get_string(3), "who": slot.get(m.get_string(1), -1)})
		else:
			var base: String = sub.trim_suffix("  (ambush)").trim_suffix(" → COUNTER")
			rec.melee[base] = rec.melee.get(base, 0) + 1
		return
	m = re_launch.search(tag)
	if m:
		rec.launches[m.get_string(1)] = rec.launches.get(m.get_string(1), 0) + 1
		return
	m = re_parry.search(tag)
	if m:
		rec.parries[slot.get(m.get_string(1), 0)] += 1
		return
	m = re_chain.search(tag)
	if m:
		rec.chains.append(int(m.get_string(1)))
		return
