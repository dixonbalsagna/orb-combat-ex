extends SceneTree
## The balance read of the combat overhaul's wave 1 (QA, EP 2026-11-30): computer against computer at one level, as the game plays a match (the hub's setup, the default planet), with whatever the tree's data switches say.
## Run it on a tree with the trial switches off and again on a copy with them on (tools/trial-switches.mjs applyRows); the last line says which were on, read from the running sim, so a run proves its own arm.
##   bash tools/godot-run.sh --path <tree> --script res://qa/godot/wave_read.gd -- <matches> <baseSeed> --level=easy|medium|hard [--arm=default|swap] [--capsec=900] [--wall=900] [--script=surge|surgehold|still|human|hold|pair]
## --script puts a scripted player on the real input hub in slot 0 against the computer, for the struggle rows (docs/design/wave1-balance-read.md): it walks at the foe and throws a stick beam every 120 ticks;
## in a struggle `surge` flicks the right stick toward him on every pulse (one tick after the pulse's own cue: sharp), `surgehold` plays the face-button layout (setup.pushMode "face"): X held for the steady push and B tapped on every pulse; `still` does nothing. `human` (face layout): X held, B tapped on 3 pulses in 4, each press uniformly within 4 ticks of the beat (so sharp only sometimes). `hold` (face layout): X held and nothing else, and its own beam is held 16 ticks (stage 1), to meet the computer's stage 1.
## `pair` (row D): BOTH slots are scripted pads. They keep 800 to 2,000 apart; each round one charges a stick beam (stick held 50 ticks) and the other a small one (16), both charges beginning before either beam is out and both released on the same tick, so
## neither is a fire-back; the charged side alternates. Both push as `human` does, each with its own draw. Read the struggles (stage, start, winner), not the match.
## For the hold-only pair, run `hold` on a copy of the tree with interrupts.json beamPlays.space.struggle.aiHit.<level> set to 0: the computer then holds and never surges.
## `chain` (window 3, chase chains): slot 0 taps X for 3 ticks every 18 and holds B 50 ticks every 150 (a heavy), no beams; the chase cues are read into `chases` (kind of the send that opened the chain, link, catches, end). Only a player taps a chase, so a computer-only match has none.
## The record also holds `closes`, `contests` and the time of each brink entry and opening (window 3).
## One line a match, "WAVE <json>"; one line at the end, "WAVE_RUN <json>". qa/wave-read.js tabulates them. Read-only: it reads the events and the state, never writes.
## Slot 0 and slot 1 are the starting slots. `swap` puts each fighter in the other's slot, so a win rate by slot and by fighter are read apart.

const BH: float = 75.0
const MID: float = 12.5 * 75.0     # beyond this is "beyond mid range" (the directive)
const AWAY: float = 200.0          # own displacement away from the rival, units a second, to count as running
const GAP: int = 30                # ticks without running that end a running spell
const SPELL_MIN: int = 60          # running ticks a spell needs to be counted (1 s)
const AFTER: int = 180             # ticks after the last running tick in which the spell's end is read
const CLOSE: float = 3.0 * 75.0    # "came back": the pair within this

var level: String = "medium"
var arm: String = "default"
var script_mode: String = ""
var r: Dictionary = {}
var _pulse_at: int = -1000          # the tick of the script of the last struggle pulse
var _pulse_new: bool = false
var _grab: Dictionary = {}          # grabber slot -> the open grab
var _fsOpen: Dictionary = {}       # the striker's slot -> {"hit": bool}: a flight strike from its start cue to zip_end
var _moodT: int = -1               # S.mood.t at the last tick counted: the mood only counts on its own ticks (not in a hit freeze)
var _after: Array = [null, null]   # in a winded stretch: its ticks so far with neither a flee spell of his nor of the other's (null: not winded)
var _spell: Array = [null, null]
var _prev: Array = [null, null]
var _dmg_last: Array = [null, null] # the last damage on each slot
var _fin: Dictionary = {}           # the last finisher_start
var _brink: Array = [null, null]    # the last brink_open on each slot
var _dec: Array = [null, null]      # the last decisive win against each slot
var _ex = null                      # the exchange last seen, for the pursuits
var _struggle: Dictionary = {}
var _shots: Dictionary = {}         # shot id -> [owner, kind]
var _wasBrink: Array = [false, false]
var _lp: Dictionary = {}           # slot -> [tick, chosen]: the launch planner's last pick, for the kind of the send that opens a rally
var _rally: Dictionary = {}
var _chase: Dictionary = {}          # slot -> the chase running: {kind (the send that opened it), catches}
var _chain: Dictionary = {}          # slot -> the last chase that ended: {kind, link, end}, so the next tap inside 40 ticks is the same chain
# 15.places.low (rulings-2026-12-05.md section 3). A SETTLEMENT is World's place: Building.place, the planet's place index (planet_world.settle; WorldCollateral._farInfo groups the far places by the same field),
# and the places reached are World's rule (docs/world/places-reached.md): the first ring's places from tick 0, a far place once a fighter has been within plans.farReach of one of its buildings
# (tested every 30 ticks). Under 10 buildings a settlement is left out. A fall is a LOW-TIER fall only if the fight was at tier 1 or 2 at every stage change of that building up to and at its fall
# (a building started at tier 3 that falls later is not one). Falls are read from the buildings (a blast past the event cap folds its falls into a count and emits no building_fall each).
var _pl_seen: Dictionary = {}     # place id -> true once reached by the far rule
var _pl_stage: Dictionary = {}    # building index -> the highest fight tier at a stage change of it
var _pl_dead: PackedByteArray = PackedByteArray()   # 1 once seen fallen
var _pl_lost: int = 0             # S.world.structuresLost at the last scan
var _pl_n: Dictionary = {}        # place id -> its buildings
var _pl_ring: Dictionary = {}     # place id -> true for the first ring's places
var _pl_low: Dictionary = {}      # place id -> [low-tier falls by the fall's tier, by the building's whole life, by the old count (events, the fall's tier)]
var _openCause: Array = ["", ""]     # why he was last opening the gap (flee rules): "escape" his escape stance; "dash, not escaping" a dash away in another stance (the lure's mark, ai.gd; a beam step-out too); "no dash" anything else


func _init() -> void:
	var pos: Array = []
	var capsec: float = 900.0
	var wall: float = 900.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--level="):
			level = a.substr(8)
		elif a.begins_with("--script="):
			script_mode = a.substr(9)
		elif a.begins_with("--arm="):
			arm = a.substr(6)
		elif a.begins_with("--capsec="):
			capsec = float(a.substr(9))
		elif a.begins_with("--wall="):
			wall = float(a.substr(7))
		else:
			pos.append(a)
	var n: int = int(pos[0]) if pos.size() > 0 else 2
	var base: int = int(pos[1]) if pos.size() > 1 else 1
	if not (level in ["easy", "medium", "hard"]) or not (arm in ["default", "swap"]) or not (script_mode in ["", "surge", "surgehold", "still", "human", "hold", "pair", "chain"]):
		print("ERROR wave_read: --level=easy|medium|hard and --arm=default|swap")
		quit(2)
		return
	SimInputData.load_and_apply()
	var done: int = 0
	for i in range(n):
		_match(base + i, capsec, int(wall * 1000.0))
		done += 1
	# what the sim itself says is on, after a match has loaded the data: the run's own proof of its arm
	print("WAVE_RUN " + JSON.stringify({"level": level, "arm": arm, "script": script_mode, "segments": _segments_on(), "segmentsData": SimBeamSeg.enabled(), "n": n, "done": done, "dataHash": str(SimReplay.dataHash({"aiLevel": level})),
		"on": {"beam_trial": DirBeamSpace.on(), "grab_charge": DirInterrupt.grabChargeOn(), "ballistic_shots": SimShots.ballistic(), "flee_rules": SimFlee.enabled(), "landmark_swing": DirSwing.lmOn(), "beam_segments": _segments_on()}}))
	quit()


## The beam stream's real state. Simulation: once beamseg-trial lands, SimBeamSeg.defaultOn() reads true whenever the trial is on, and SimBeamSeg.enabled() is only the data switch; before it lands only the data switch exists. Looked up by name, so this script runs on a tree either side of it. (A class cannot be asked has_method directly, hence the loaded script.)
func _segments_on() -> bool:
	var s: GDScript = load("res://sim/core/beam_seg.gd")
	if s.has_method("defaultOn"):
		return bool(s.call("defaultOn"))
	return SimBeamSeg.enabled()


func _match(seed_: int, capsec: float, wall_ms: int) -> void:
	var hub := SimInputHub.new()
	var su: Dictionary = hub.setup().duplicate()
	su["intro"] = false
	su["aiLevel"] = level
	if script_mode in ["surgehold", "human", "hold", "pair"]:
		su["pushMode"] = "face"
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_ * 7919 + 17
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": script_mode == "", "p2": script_mode != "pair"}, su)
	SimGolden.applyArm(arm, S.fighters)
	var held: Dictionary = {}
	var st := {"phase": 0, "until": 0, "at": 120, "press": [], "rng": rng}
	if script_mode != "":
		hub.set_pad_has_right_stick(0, true)
		hub.pad_button(0, "west", true)   # one press claims slot 0 for pad 0
		hub.pad_button(0, "west", false)
	_pulse_at = -1000
	_pulse_new = false
	var pair := {"held": [{}, {}], "press": [[], []], "rng": [RandomNumberGenerator.new(), RandomNumberGenerator.new()], "c0": -1, "next": 120, "round": seed_ % 2, "pulseAt": -1000}
	for i in range(2):
		pair.rng[i].seed = seed_ * 31 + 5 + i * 977
	if script_mode == "pair":
		hub.set_pad_has_right_stick(1, true)
		hub.pad_button(1, "west", true)
		hub.pad_button(1, "west", false)
	var fs: Array = S.fighters
	r = {"seed": seed_, "arm": arm, "level": level, "names": [fs[0].name, fs[1].name], "T": 0.0, "ticks": 0, "winner": -1, "ko": null, "timeCap": false, "walled": false,
		"tier": [1, 1], "away": [0, 0], "far": 0, "spells": [], "pursuits": [], "turned": [0, 0], "winded": [0, 0], "brinkOpens": [], "grabs": [], "grabRefused": {},
		"beamFire": [0, 0], "beamOut": [], "struggles": [], "shots": [{}, {}], "dmg": [{}, {}], "launches": [0, 0], "buildingHits": 0, "falls": 0, "swings": [], "mid": {}, "brinkIn": [], "back": [{}, {}], "opening": [{}, {}], "script": script_mode, "windedTicks": [0, 0], "minWind": [100.0, 100.0], "windedAt": [], "windedBy": [[0, 0, 0], [0, 0, 0]], "windAfter": [], "mood": [0, 0, 0], "actAt": [-1.0, -1.0, -1.0], "brinkAct": 0, "fs": {"n": 0, "clean": 0, "countered": 0, "caught": 0, "ends": {}}, "fallsByTier": {}, "closes": [], "contests": [], "rallies": [], "chases": [], "backsBrink": []}
	_grab = {}
	_spell = [null, null]
	_fsOpen = {}
	_after = [null, null]
	_moodT = -1
	_prev = [null, null]
	_dmg_last = [null, null]
	_fin = {}
	_brink = [null, null]
	_dec = [null, null]
	_ex = null
	_struggle = {}
	_shots = {}
	_wasBrink = [false, false]
	_openCause = ["", ""]
	_lp = {}
	_rally = {}
	_chase = {}
	_chain = {}
	_places_start(S)
	var t: int = 0
	var wall0: int = Time.get_ticks_msec()
	while (S.T < capsec or S.game.ko != null) and not (S.game.ko != null and S.game.koT > 3.0) and t < 200000:
		if (t & 255) == 0 and Time.get_ticks_msec() - wall0 > wall_ms:
			r.walled = true
			break
		if script_mode == "":
			SimCore.step(S)
		elif script_mode == "pair":
			_drivePair(S, hub, t, pair)
		else:
			_drive(S, hub, t, st, held)
		t += 1
		_feed(S, t)
		_places(S, t)
		S.out.fx.clear()   # this run is the sim's host: it drains the event and feed lists, or they grow for the whole match and every tick is read again
		S.out.feed.clear()
	r.ticks = t
	if r.ko == null:
		r.T = float(S.T)
	r.timeCap = bool(S.game.timeCap)
	for i in range(2):
		_closeSpell(S, i, "ko" if r.ko != null else "unfinished")
	for a in _grab.keys():
		_endGrab(a, "unfinished")
	if not _struggle.is_empty():
		_struggle.how = "unfinished"
		r.struggles.append(_struggle)
	for i in range(2):
		if _after[i] != null:   # a match that ended without a KO
			r.windAfter.append(snappedf(float(_after[i]) / 60.0, 0.01))
			_after[i] = null
	_places_end(S)
	print("WAVE " + JSON.stringify(r))
	SimCore.dispose(S)


## One tick of the scripted player (slot 0), as the host drives a pad (render/core/sim_host.gd): it tells the hub whether he is in a struggle and whether his push is the stick, then steps.
func _drive(S, hub: SimInputHub, t: int, st: Dictionary, held: Dictionary) -> void:
	var me = S.fighters[0]
	var foe = S.fighters[1]
	var side: float = 1.0 if SimWrap.sdx(me.x, foe.x) >= 0.0 else -1.0
	var struggling: bool = SimDir.inStruggle(S, me)
	if _pulse_new:
		_pulse_new = false
		_pulse_at = t
		# the human: whether he presses for the NEXT pulse, and how far off its beat (30 ticks on; the press the step after a cue lands one tick past its beat)
		var hr: RandomNumberGenerator = st.rng
		var off: int = hr.randi_range(-4, 4)
		if hr.randf() < 0.75:
			st.press.append(t + 30 + off - 1)   # queued: a late press for the last beat is still to come when this one's cue arrives
	if struggling:
		_btn(hub, held, "rb", false)
		hub.pad_stick(0, 0.0, 0.0)
		st.phase = 0
		st.at = t + 120
		var since: int = t - _pulse_at   # 0: the step right after the pulse's cue
		var tap: bool = _pulse_at > 0 and since < 4
		var htap: bool = false
		for p in st.press:
			htap = htap or (t >= int(p) and t < int(p) + 3)
		st.press = st.press.filter(func(p): return t < int(p) + 3)
		hub.pad_stick_right(0, side if script_mode == "surge" and tap else 0.0, 0.0)
		_btn(hub, held, "west", script_mode in ["surgehold", "human", "hold"])
		_btn(hub, held, "east", (script_mode == "surgehold" and tap) or (script_mode == "human" and htap))
	else:
		_pulse_at = -1000
		st.press = []
		_btn(hub, held, "west", false)
		_btn(hub, held, "east", false)
		var dx: float = SimWrap.sdx(me.x, foe.x)
		var dy: float = foe.y - me.y
		hub.pad_stick(0, signf(dx) if absf(dx) > 110.0 else 0.0, signf(dy) if absf(dy) > 40.0 else 0.0)
		# "chain": the tapper. No beams; X is pressed for 3 ticks every 18 (inside the chase's nextTicks 20), so every send he throws is followed by taps (DirChaseTap), and the collector's chase cues read the chain's length by the send's kind
		if script_mode == "chain":
			# and a heavy every 150 ticks (B held 50 and let go, as orbs_player.gd's kit throws it), the blow that sends most often: the tapper's X waits while it is held
			var heavy: bool = (t % 150) >= 20 and (t % 150) < 70
			_btn(hub, held, "east", heavy)
			_btn(hub, held, "west", (not heavy) and (t % 18) < 3)
			st.phase = 9
		# a stick beam every 120 ticks: RB, then the right stick toward him for 50 ticks, let go to fire, RB up (orbs_player.gd's beam)
		match int(st.phase):
			0:
				hub.pad_stick_right(0, 0.0, 0.0)
				if t >= int(st.at):
					_btn(hub, held, "rb", true)
					st.phase = 1
					st.until = t + 6
			1:
				if t >= int(st.until):
					hub.pad_stick_right(0, side, 0.0)
					st.phase = 2
					st.until = t + (16 if script_mode == "hold" else 50)
			2:
				hub.pad_stick_right(0, side, 0.0)
				if t >= int(st.until):
					hub.pad_stick_right(0, 0.0, 0.0)
					st.phase = 3
					st.until = t + 6
			3:
				if t >= int(st.until):
					_btn(hub, held, "rb", false)
					st.phase = 0
					st.at = t + 120
	hub.set_humans(true, false)
	hub.set_struggle(0, struggling, struggling and DirBeam.pushModeOf(S, me) == "stick")
	var its: Array = [hub.intent(0), null]
	var pausing: bool = S.pause.left > 0
	if SimCore.step(S, its):
		hub.consumed()
	elif pausing:
		if S.pause.left > 0:
			hub.drop_edges()
		else:
			hub.resume()


## One tick of the two scripted pads of row D (see the header).
func _drivePair(S, hub: SimInputHub, t: int, p: Dictionary) -> void:
	var fs: Array = S.fighters
	var struggling: bool = SimDir.inStruggle(S, fs[0])
	if _pulse_new:
		_pulse_new = false
		for i in range(2):
			var off: int = p.rng[i].randi_range(-4, 4)
			if p.rng[i].randf() < 0.75:
				p.press[i].append(t + 30 + off - 1)
	if struggling:
		p.c0 = -1
		p.next = t + 150
	elif int(p.c0) < 0 and t >= int(p.next) and fs[0].state == "free" and fs[1].state == "free":
		p.c0 = t
		p.round = int(p.round) + 1
	var big: int = int(p.round) % 2
	var c: int = t - int(p.c0) if int(p.c0) >= 0 else -1
	for i in range(2):
		var me = fs[i]
		var foe = fs[1 - i]
		var dx: float = SimWrap.sdx(me.x, foe.x)
		var dy: float = foe.y - me.y
		var side: float = 1.0 if dx >= 0.0 else -1.0
		var htap: bool = false
		for q in p.press[i]:
			htap = htap or (t >= int(q) and t < int(q) + 3)
		p.press[i] = p.press[i].filter(func(q): return t < int(q) + 3)
		if not struggling:
			p.press[i] = []
		_btnAt(hub, p.held[i], i, "west", struggling)
		_btnAt(hub, p.held[i], i, "east", struggling and htap)
		# the charge: RB, then the right stick toward him from `from` to tick 56 of the round, when both let go
		var from: int = 6 if i == big else 40
		var rb: bool = c >= from - 6 and c < 62 and not struggling
		var stick: bool = c >= from and c < 56 and not struggling
		_btnAt(hub, p.held[i], i, "rb", rb)
		hub.pad_stick_right(i, side if stick else 0.0, 0.0)
		var mx: float = 0.0
		if not struggling:
			if absf(dx) > 2000.0:
				mx = side
			elif absf(dx) < 800.0:
				mx = -side
		hub.pad_stick(i, mx, signf(dy) if absf(dy) > 60.0 and not struggling else 0.0)
	if c >= 62:
		p.c0 = -1
		p.next = t + 90
	hub.set_humans(true, true)
	for i in range(2):
		hub.set_struggle(i, SimDir.inStruggle(S, fs[i]), false)
	var its: Array = [hub.intent(0), hub.intent(1)]
	var pausing: bool = S.pause.left > 0
	if SimCore.step(S, its):
		hub.consumed()
	elif pausing:
		if S.pause.left > 0:
			hub.drop_edges()
		else:
			hub.resume()


func _btnAt(hub: SimInputHub, held: Dictionary, slot: int, name: String, down: bool) -> void:
	if down != held.has(name):
		if down:
			held[name] = true
		else:
			held.erase(name)
		hub.pad_button(slot, name, down)


func _btn(hub: SimInputHub, held: Dictionary, name: String, down: bool) -> void:
	if down != held.has(name):
		if down:
			held[name] = true
		else:
			held.erase(name)
		hub.pad_button(0, name, down)


func _inc(d: Dictionary, k: String, by: float = 1.0) -> void:
	d[k] = d.get(k, 0) + by


func _places_start(S) -> void:
	_pl_seen = {}
	_pl_stage = {}
	_pl_n = {}
	_pl_ring = {}
	_pl_low = {}
	_pl_dead = PackedByteArray()
	_pl_dead.resize(S.buildings.size())
	_pl_lost = int(S.world.structuresLost)
	var nring: int = S.bFirst if S.bFirst > 0 else S.buildings.size()   # the first ring's buildings: S.bFirst (places everywhere); all of them with none
	for bi in range(S.buildings.size()):
		var pid: int = int(S.buildings[bi].place)
		_pl_n[pid] = int(_pl_n.get(pid, 0)) + 1
		if bi < nring:
			_pl_ring[pid] = true


func _places(S, t: int) -> void:
	var fs: Array = S.fighters
	var ft: int = maxi(int(fs[0].tier), int(fs[1].tier))
	if t % 30 == 1:
		var reach: float = float(WorldField.data().get("plans", {}).get("farReach", 9000.0))
		for ri in range(2):
			for rbi in WorldStructures.near(S, fs[ri].x, reach):
				var rb = S.buildings[rbi]
				if absf(SimWrap.sdx(fs[ri].x, rb.x)) <= reach:
					_pl_seen[int(rb.place)] = true
	for e in S.out.fx:   # stage changes first: a fall's own stage change is emitted just after its building_fall, in the same tick
		if e.type == "building_stage":
			var sb: int = int(e.b)
			_pl_stage[sb] = maxi(int(_pl_stage.get(sb, 0)), ft)
		elif e.type == "building_fall" and ft <= 2:
			var op: int = int(S.buildings[int(e.b)].place)
			var orow: Array = _pl_low.get(op, [0, 0, 0])
			orow[2] += 1
			_pl_low[op] = orow
	var lost: int = int(S.world.structuresLost)
	if lost != _pl_lost:
		_pl_lost = lost
		if _pl_dead.size() < S.buildings.size():
			_pl_dead.resize(S.buildings.size())
		for bi in range(S.buildings.size()):
			if _pl_dead[bi] == 0 and not S.buildings[bi].alive:
				_pl_dead[bi] = 1
				var pid: int = int(S.buildings[bi].place)
				var row: Array = _pl_low.get(pid, [0, 0, 0])
				if ft <= 2:
					row[0] += 1
				if maxi(ft, int(_pl_stage.get(bi, 0))) <= 2:
					row[1] += 1
				_pl_low[pid] = row


func _places_end(S) -> void:
	var worst: Array = [0.0, 0.0, 0.0]
	var list: Array = []
	var n_reached: int = 0
	for pid in _pl_n:
		if not (_pl_seen.has(pid) or _pl_ring.has(pid)):
			continue
		n_reached += 1
		if int(_pl_n[pid]) < 10:
			continue
		var row: Array = _pl_low.get(pid, [0, 0, 0])
		for k in range(3):
			worst[k] = maxf(float(worst[k]), float(row[k]) / float(_pl_n[pid]))
		if int(row[0]) + int(row[1]) + int(row[2]) > 0:
			list.append([int(pid), int(_pl_n[pid]), int(row[0]), int(row[1]), int(row[2])])
	r["placesLow"] = {"reached": n_reached, "seen": _pl_seen.size(), "worst": [snappedf(worst[0], 0.0001), snappedf(worst[1], 0.0001), snappedf(worst[2], 0.0001)], "list": list}   # worst: by the fall's tier, by the building's whole life (the count), the old count; list: [place, buildings, the three falls]


func _endGrab(a: int, how: String) -> void:
	if _grab.has(a):
		var g: Dictionary = _grab[a]
		g.end = ("clinch: " if g.clinch else "") + how
		r.grabs.append([a, g.t, g.end])
		_grab.erase(a)


func _closeSpell(S, i: int, out: String) -> void:
	var s = _spell[i]
	if s == null:
		return
	_spell[i] = null
	if int(s.run) >= SPELL_MIN:
		r.spells.append({"r": i, "t": s.t0, "run": s.run, "hitWhile": s.hitWhile, "out": out, "brink": s.brink})


func _feed(S, t: int) -> void:
	var fs: Array = S.fighters
	for e in S.out.fx:
		var type: String = e.type
		if type == "cue":
			var k: String = str(e.kind)
			var x: String = str(e.text)
			var who: int = int(e.actor)
			if k == "beam_pulse":
				_pulse_new = true
			if (k == "beam_surge" or k == "beam_stray") and who >= 0 and who <= 1 and not _struggle.is_empty():
				var key: String = "stray" if k == "beam_stray" else x
				_inc(_struggle.press[who], key)
			if k == "beam_end" and not _struggle.is_empty():
				_struggle.winner = who
				_struggle.how = str(e.source) if str(e.source) != "" else x
				_struggle.dur = t - int(_struggle.t)
				r.struggles.append(_struggle)
				_struggle = {}
				continue
			if who < 0 or who > 1:
				continue
			if (k == "zip_light" or k == "zip_heavy" or k == "zip_big") and (str(e.source) == "x" or str(e.source) == "y" or str(e.source) == "b"):
				_fsOpen[who] = {"hit": false}   # a flight strike: the old zip's cues name no button
				r.fs.n += 1
			elif k == "zip_end" and _fsOpen.has(who):
				_inc(r.fs.ends, x)
				if bool(_fsOpen[who].hit):
					r.fs.clean += 1
				if x == "countered":
					r.fs.countered += 1
				elif x == "caught":
					r.fs.caught += 1
				_fsOpen.erase(who)
			if k == "chase":
				if x == "start":
					var ck: Array = _lp.get(who, [-100000, ""])
					var prev = _chain.get(who)
					if prev != null and t - int(prev.end) <= 40:
						_chase[who] = {"kind": prev.kind, "catches": 0, "link": int(prev.link) + 1, "t": t}   # the next tap of the same chain: the send that opened it names it
					else:
						_chase[who] = {"kind": str(ck[1]) if t - int(ck[0]) <= 600 else "", "catches": 0, "link": 1, "t": t}
				elif (x == "catch" or x == "landing" or x == "stopped" or x == "teched") and _chase.has(who):   # a catch is the chase's last cue (DirChase._end)
					if x == "catch":
						_chase[who].catches += 1
					r.chases.append({"a": who, "kind": _chase[who].kind, "catches": int(_chase[who].catches), "end": x, "link": int(_chase[who].link), "t": int(_chase[who].t), "e": t})
					_chain[who] = {"kind": _chase[who].kind, "link": int(_chase[who].link), "end": t}
					_chase.erase(who)
			if k == "rally_link" and x == "send":
				var lk: Array = _lp.get(who, [-100000, ""])
				_rally = {"a": who, "t": t, "kind": str(lk[1]) if t - int(lk[0]) <= 240 else "", "sold": float(e.k) > 0.5}
			elif k == "rally_end":
				r.rallies.append({"a": who, "kind": str(_rally.get("kind", "?")), "n": int(e.n), "k": int(e.k), "why": x, "dur": snappedf(float(e.dur), 1.0), "sold": bool(_rally.get("sold", false))})
				_rally = {}
			if k == "grapple_catch":
				if x == "tell":
					_endGrab(who, "superseded")
					_grab[who] = {"t": t, "clinch": false}
				elif x == "miss" and int(e.n) == -1:
					r.grabs.append([who, t, "miss at the press (too far)"])
				elif x == "miss":
					_endGrab(who, "miss on a full charge" if int(e.n) == -2 else "miss")
				elif x == "stopped":
					_endGrab(who, "stopped by a blow")
			elif k == "grapple_clinch" and x == "start":
				if not _grab.has(who):
					_grab[who] = {"t": t, "clinch": false}
				_grab[who].clinch = true
			elif k == "grapple_end":
				var a: int = who if _grab.has(who) else 1 - who   # the cue's actor may be either of the pair
				_endGrab(a, x)
			elif k == "grapple_refused":
				_inc(r.grabRefused, x)
			elif k == "beam_fire":
				r.beamFire[who] += 1
			elif k == "beam_struggle" and x == "start":
				var d: int = 1 - who
				_struggle = {"a": who, "t": t, "mid": snappedf(float(e.x), 0.001), "tier": [int(fs[who].tier), int(fs[d].tier)], "stage": [int(DirBeamMove.fired(fs[who])), int(DirBeamMove.fired(fs[d]))], "winner": -2, "how": "", "press": [{}, {}]}
			elif k == "turned_back" and x == "on":
				r.turned[who] += 1
				if fs[who].brink:
					r.backsBrink.append([who, snappedf(float(S.T), 0.01)])   # he turned his back while on the brink (Game Design section 7: F6 reads these)
			elif k == "winded" and x == "on":
				r.winded[who] += 1
				r.windedAt.append([who, bool(fs[who].brink), snappedf(float(S.T), 0.01)])   # R3: does the computer tire while on the brink
		elif type == "beam_outcome":
			r.beamOut.append([int(e.actor), str(e.kind)])
		elif type == "damage":
			var v: int = int(e.victim)
			var at: int = int(e.attacker)
			if v >= 0 and v <= 1:
				var kd: String = str(e.kind) + (("/" + str(e.weight)) if str(e.weight) != "" else "")
				if _fsOpen.has(at) and bool(e.number) and float(e.amount) > 0.0 and str(e.kind) != "guard":
					_fsOpen[at].hit = true   # clean: the striker dealt damage that was not through a guard while the strike was open
				_dmg_last[v] = {"t": t, "kind": kd, "by": at}
				if at >= 0 and at <= 1 and at != v:
					_inc(r.dmg[at], str(e.kind), float(e.amount))
					# a running spell: hit while running, or the hit that ends it; only a melee blow of his own says he turned to fight (a shot or a beam may have left him earlier)
					var by: String = "shot" if str(e.kind) == "blast" else (str(e.kind) if str(e.kind) in ["beam", "impact"] else "melee")
					var s = _spell[v]
					if s != null:
						if t - int(s.last) <= 1:
							s.hitWhile += 1
						else:
							s.brink = s.brink or bool(fs[v].brink)
							_closeSpell(S, v, "hit: " + by)
					var s2 = _spell[at]
					if s2 != null and t - int(s2.last) > 1 and by == "melee":
						_closeSpell(S, at, "turned and landed a blow")
		elif type == "brink_enter" or type == "brink_exit":
			var bw: int = int(e.actor)
			if bw >= 0 and bw <= 1:
				r.brinkIn.append([bw, type.substr(6), snappedf(float(S.T), 0.01)])
		elif type == "brink_open":
			var loser: int = int(e.actor)
			var winner: int = int(e.target)
			# the sim's brink_open: actor the fighter on the brink, target his rival
			if loser >= 0 and loser <= 1:
				_brink[loser] = {"t": t, "kind": str(e.kind)}
				r.brinkOpens.append({"v": loser, "t": t, "T": snappedf(float(S.T), 0.01), "kind": str(e.kind), "ran": _spell[loser] != null, "turned": fs[loser].fle != null and fs[loser].fle.back, "cause": _openCause[loser]})
		elif type == "brink_close":
			var bc: int = int(e.actor)
			if bc >= 0 and bc <= 1:
				r.closes.append([bc, str(e.kind), snappedf(float(S.T), 0.01)])   # the opening on him closed: won (he won a decisive exchange), survived (a finisher) or rally
		elif type == "finisher_contest":
			var ct: int = int(e.target)
			if ct >= 0 and ct <= 1:
				r.contests.append([ct, snappedf(float(e.chance), 0.001), bool(e.survived), snappedf(float(S.T), 0.01)])
		elif type == "launch_plan":
			var lpa: int = int(e.actor)
			if lpa >= 0 and lpa <= 1:
				_lp[lpa] = [t, str(e.chosen)]
		elif type == "decisive":
			var lo: int = int(e.loser)
			if lo >= 0 and lo <= 1:
				_dec[lo] = {"t": t, "why": str(e.kind)}
		elif type == "finisher_start":
			_fin = {"t": t, "by": int(e.actor), "on": int(e.target)}
		elif type == "ko":
			var w: int = int(e.winner)
			var l: int = int(e.loser)
			if r.ko == null and l >= 0 and l <= 1:
				r.winner = w
				r.T = float(S.T)
				var d = _dmg_last[l]
				var fin: bool = not _fin.is_empty() and int(_fin.on) == l and t - int(_fin.t) <= 900
				r.ko = {"loser": l, "blow": d.kind if d != null and t - int(d.t) <= 30 else "none seen", "finisher": fin,
					"finisherKind": _brink[l].kind if _brink[l] != null else "", "why": _dec[l].why if _dec[l] != null else "", "turned": fs[l].fle != null and fs[l].fle.back}
		elif type == "shot_fire":
			var o: int = int(e.actor)
			_shots[int(e.id)] = [o, str(e.kind)]
			if o >= 0 and o <= 1:
				_inc(r.shots[o], str(e.kind) + ".fire")
		elif type == "shot_hit":
			var o: int = int(e.actor)
			var v: int = int(e.victim)
			if o >= 0 and o <= 1:
				_inc(r.shots[o], str(e.kind) + ".hit." + str(e.outcome) + ("" if v != o else " (own)"))
		elif type == "shot_deflect" or type == "shot_clash":
			var sh = _shots.get(int(e.id), null)
			if sh != null and int(sh[0]) >= 0 and int(sh[0]) <= 1:
				_inc(r.shots[int(sh[0])], str(sh[1]) + "." + type.substr(5))
		elif type == "shot_end":
			var sh = _shots.get(int(e.id), null)
			if sh != null and int(sh[0]) >= 0 and int(sh[0]) <= 1:
				_inc(r.shots[int(sh[0])], str(sh[1]) + ".end." + str(e.cause))
		elif type == "launch":
			var by: int = int(e.actor)
			if by >= 0 and by <= 1:
				r.launches[by] += 1
		elif type == "building_hit":
			r.buildingHits += 1
		elif type == "building_fall":
			r.falls += 1
			_inc(r.fallsByTier, str(maxi(int(fs[0].tier), int(fs[1].tier))))   # destruction by the fight's tier (the higher fighter's) at the fall
		elif type == "swing_start":
			r.swings.append([str(e.kind), snappedf(float(e.amount), 1.0)])
	# the pursuit exchanges: the director's "slips away or caught"
	var ex = S.dirS.ex
	if ex != null and ex != _ex and str(ex.tpl) == "pursuit" and str(ex.branch) != "":
		_ex = ex
		var run_down: bool = false
		for b in ex.beats:
			if b.op == "launch" and b.args is Dictionary and b.args.get("runDown", false):
				run_down = true
		r.pursuits.append({"d": fs.find(ex.D), "branch": str(ex.branch), "runDown": run_down})
	# running, from where he actually went since the last tick (the same read as combat_core.gd)
	var gx: float = SimWrap.sdx(fs[0].x, fs[1].x)
	var gy: float = fs[1].y - fs[0].y
	var gap: float = Vector2(gx, gy).length()
	if S.game.ko == null and gap > MID:
		r.far += 1
	for i in range(2):
		var f = fs[i]
		r.tier[i] = maxi(int(r.tier[i]), int(f.tier))
		var running: bool = false
		if S.game.ko == null and f.state == "free" and _prev[i] != null and gap > MID:
			var dir: float = 1.0 if i == 0 else -1.0
			var mx: float = SimWrap.sdx(_prev[i].x, f.x)
			var my: float = f.y - _prev[i].y
			running = -(mx * gx * dir + my * gy * dir) / maxf(1.0, gap) * 60.0 > AWAY
		_prev[i] = Vector2(f.x, f.y)
		var s = _spell[i]
		if running:
			r.away[i] += 1
			if s != null and t - int(s.last) > GAP:
				_closeSpell(S, i, "got away (ran again)")
				s = null
			if s == null:
				_spell[i] = {"t0": t, "last": t, "run": 1, "hitWhile": 0, "brink": false}
			else:
				s.last = t
				s.run += 1
			_spell[i].brink = _spell[i].brink or bool(f.brink)
		elif s != null:
			if int(s.run) < SPELL_MIN and t - int(s.last) > GAP:
				_spell[i] = null
			elif t - int(s.last) >= AFTER:
				_closeSpell(S, i, "got away" if gap > CLOSE else "came back, no blow")
	# the mood (spec-wounds section 9): ticks in each band (calm, tense, frenzied), when acts 2, 3 and 4 began, and the act on the first brink's own tick (rulings-2026-12-04.md)
	var mt: int = int(S.mood.t)
	if mt != _moodT and S.game.ko == null:
		_moodT = mt
		r.mood[int(S.mood.band)] += 1
		for a in range(2, 5):
			if int(S.mood.act) >= a and float(r.actAt[a - 2]) < 0.0:
				r.actAt[a - 2] = snappedf(float(S.T), 0.01)
	if int(r.brinkAct) == 0 and (bool(fs[0].brink) or bool(fs[1].brink)):
		r.brinkAct = int(S.mood.act)
	# the wind (R2, R3): how long each fighter is winded, and how low it gets
	for i in range(2):
		var fw = fs[i]
		if fw.fle != null and S.game.ko == null:
			if fw.fle.winded:
				r.windedTicks[i] += 1
				# what was going on while winded: [he is opening the gap, the other is, neither] (the recast winded row)
				var other_open: bool = fs[1 - i].fle != null and fs[1 - i].fle.opening
				r.windedBy[i][0 if fw.fle.opening else (1 if other_open else 2)] += 1
			r.minWind[i] = minf(float(r.minWind[i]), snappedf(float(fw.fle.wind), 0.1))
	# after a flee spell (rulings-2026-12-03.md): one figure for each winded stretch (from winded to the wind back, or the match's end): its time with neither a flee spell of his (so he is
	# not fleeing) nor of the other's (so he is not chasing). A winded stretch starts inside his own spell, so this is the time after it. A spell is the flee rules' own count: the opening
	# count above 0, or the back still turned. A spell that flickers back on does not split the stretch.
	for i in range(2):
		var fa = fs[i]
		if fa.fle == null:
			continue
		if fa.fle.winded and S.game.ko == null:
			if _after[i] == null:
				_after[i] = 0
			var mine: bool = int(fa.fle.openT) > 0 or bool(fa.fle.back)
			var theirs: bool = fs[1 - i].fle != null and (int(fs[1 - i].fle.openT) > 0 or bool(fs[1 - i].fle.back))
			if not mine and not theirs:
				_after[i] += 1
		elif _after[i] != null:
			r.windAfter.append(snappedf(float(_after[i]) / 60.0, 0.01))
			_after[i] = null
	# flag 5 (Game Design): who opens the gap and turns his back, and why (read from the flee state, the computer's own stance and the dash he holds; nothing is called that could move the sim)
	for i in range(2):
		var f = fs[i]
		if f.fle == null or S.game.ko != null:
			continue
		if f.fle.opening:
			var c: String = "no dash"
			if f.ai != null and f.ai.st == 3.0:
				c = "escape"
			elif f.input != null and f.input.dash:
				c = "dash, not escaping"
			_openCause[i] = c
			_inc(r.opening[i], c)
		if f.fle.back:
			_inc(r.back[i], str(_openCause[i]))
	var mx0: float = SimWrap.wrap(fs[0].x + gx * 0.5)
	if t % 30 == 0 and S.game.ko == null:
		_inc(r.mid, String(WorldBiomes.biomeAt(mx0)))
