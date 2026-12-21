extends SceneTree
## The snap's sounds (docs/audio/snap-sounds.md; audio/audio_snap.gd; Encounter's snap on Simulation's gravity well).
##   bash tools/godot-run.sh --path . --script res://audio/tools/snap_check.gd [-- --out=DIR]
## In any build: the sounds render and sit at their levels, the cues map by their text, the held loop starts, follows and stops, and
## with the file's `enabled` false nothing plays. In a build with the well (main with Encounter's and Simulation's work in), it also
## scripts real snaps through the sim: the push-off on the tick the dart leaves, each kind of miss, the held-away charge, none of it
## with the well off, and the sim's state the same with the sound read or not. --out=DIR (the well only) writes each scripted moment
## as a WAV, mixed from the cues that fired, at the game's level. The last line is the verdict.

const BH: float = 75.0
const RATE: int = 24000
const NEW_IDS: Array = ["snap.go", "snap.miss", "amb.snaphold"]
var failed: int = 0
var bank: AudioBank
var out_dir: String = ""


func ok(c: bool, what: String) -> void:
	print(("ok    " if c else "FAIL  ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out_dir = a.substr(6)
	_run.call_deferred()


func _run() -> void:
	bank = AudioBank.new()
	var probe := AudioCues.new(bank)
	var well: bool = probe.snap.snap_bit != 0 and ResourceLoader.exists("res://sim/core/well.gd")
	print("the well is %s this build" % ("IN" if well else "NOT in"))
	_sounds(well)
	_mapping()
	if well:
		_real()
		_off()
		_computer()
	else:
		print("skip  the scripted snaps need the well; the rows above stand on their own")
	await _voices()
	print("SNAP SOUND: %d check(s) failed" % failed)
	quit(1 if failed > 0 else 0)


func _sounds(well: bool) -> void:
	print("--- the sounds")
	var cfg: Dictionary = bank.snap
	ok(bool(cfg.get("enabled", false)), "snap_cues.json is enabled (it makes no sound until the sim sends a snap)")
	for id in NEW_IDS:
		var good: bool = bank.has_sound(id)
		var peak: float = -99.0
		var secs: float = 0.0
		if good:
			for v in range(bank.variants(id)):
				var buf: PackedFloat32Array = bank.buffer(id, v)
				peak = maxf(peak, linear_to_db(maxf(AudioDsp.peak(buf), 1e-6)))
				secs = float(buf.size()) / float(bank.rate_of(id))
		var want: float = float(bank._recipe(id).get("peak_db", 0.0))
		ok(good and absf(peak - want) < 0.3 and secs > 0.15 and secs <= 2.01, "%-13s renders: %.2f s, peak %.1f dB (%d variants)" % [id, secs, peak, bank.variants(id)])
	var whoosh: float = float(bank.impacts.sounds["rush.whoosh"].peak_db) + float(AudioBank.load_json("res://audio/data/carry_cues.json").rush.gain_db)
	var heavy: float = float(bank.impacts.sounds["impact.heavy"].peak_db)
	var go: float = float(cfg.sounds["snap.go"].peak_db) + float(cfg.go.light.gain_db)
	var go_h: float = float(cfg.sounds["snap.go"].peak_db) + float(cfg.go.heavy.gain_db)
	var miss: float = float(cfg.sounds["snap.miss"].peak_db) + float(cfg.miss.commit.gain_db)
	var hold: float = float(cfg.beds.snaphold.peak_db) + float(cfg.hold.gain_db_full) + float(cfg.hold.heavy_db)
	ok(go > whoosh and go_h < heavy, "the push-off is over the lunge's whoosh (%.1f over %.1f dB) and under a heavy hit (%.1f under %.1f)" % [go, whoosh, go_h, heavy])
	ok(miss < go and hold < go, "the miss's brake (%.1f dB) and the held charge at its fullest (%.1f) are quieter than the push-off" % [miss, hold])
	ok(int(cfg.go.priority) > int(AudioBank.load_json("res://audio/data/carry_cues.json").rush.priority) and int(cfg.go.priority) < 70 and int(cfg.miss.priority) < int(cfg.go.priority) and int(cfg.hold.priority) < int(cfg.miss.priority), "movement's place on the ladder: push-off %d, miss %d, held charge %d" % [int(cfg.go.priority), int(cfg.miss.priority), int(cfg.hold.priority)])
	var extra: Array = bank.extra_ids()
	var warmed: int = 0
	for id in NEW_IDS:
		if extra.has(id):
			warmed += 1
	ok(warmed == (NEW_IDS.size() if well else 0), "the warm-up renders them %s (%d of %d)" % ["in a build with the well" if well else "in no build without the well", warmed, NEW_IDS.size()])


func _match(p_seed: int, setup: Dictionary, ai: bool = false) -> SimState:
	var S := SimCore.createSim()
	var su: Dictionary = {"horde": false}      # the one-on-one the snap is about: Pile-On (on in the data in Orb's full state) has no snaps to read here
	su.merge(setup, true)
	SimCore.newMatch(S, p_seed, {"p1": ai, "p2": ai}, su)
	return S


## The events one sim cue makes, taken out of the match so nothing else is read with them.
func _event(S: SimState, actor: int, kind: String, text: String) -> Array:
	S.out.fx.clear()
	SimFx.cue(S, S.fighters[actor], kind, text, "")
	var ev: Array = S.out.fx.duplicate()
	S.out.fx.clear()
	return ev


func _ours(list: Array) -> Array:
	return list.filter(func(c): return String(c.sound) in NEW_IDS or String(c.stop_group).begins_with("snaphold.") or String(c.group).begins_with("snaphold."))


func _mapping() -> void:
	print("--- the cues")
	var S := _match(41, {"v2": [true, true], "intro": false})
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var gains: Dictionary = {}
	for why in ["commit", "escape", "drift"]:
		var r: Array = _ours(ac.consume(S, _event(S, 0, "snap_miss", why)))
		var good: bool = r.size() == 1 and r[0].sound == "snap.miss" and absf(r[0].x - S.fighters[0].x) < 0.01
		if good:
			gains[why] = [r[0].gain_db, r[0].pitch]
		ok(good, "snap_miss \"%s\": the brake at the attacker (%s)" % [why, "%.1f dB, pitch %.2f" % [r[0].gain_db, r[0].pitch] if good else str(r.size())])
	var M: Dictionary = bank.snap.miss
	ok(gains.size() == 3 and float(M.commit.gain_db) > float(M.escape.gain_db) and float(M.escape.gain_db) > float(M.drift.gain_db) and gains.commit[1] > gains.drift[1] and gains.commit[0] > gains.drift[0], "a slip the rival earned is the loudest and brightest, a drift the softest")
	ok(_ours(ac.consume(S, _event(S, 0, "lunge_light", "lunge"))).is_empty(), "a lunge that is no snap makes no snap sound")
	S.tick = 100
	var r0: Array = _ours(ac.consume(S, _event(S, 1, "charge_in_place", "light")))
	ok(r0.size() == 1 and r0[0].loop and not r0[0].update and r0[0].sound == "amb.snaphold" and r0[0].group == "snaphold.1" and r0[0].ttl_ms > 0, "charge_in_place starts a loop on the one charging, which fades by itself if nothing feeds it")
	var ups: Array = []
	for t in range(101, 100 + int(bank.snap.hold.full_ticks) + 1):
		S.tick = t
		ups.append_array(_ours(ac.consume(S, [])))
	var want: int = int(float(bank.snap.hold.full_ticks) / float(bank.snap.hold.update_every))
	ok(ups.size() == want and ups.all(func(c): return c.update and c.group == "snaphold.1"), "held, it is followed every %d ticks (%d updates in %d)" % [int(bank.snap.hold.update_every), ups.size(), int(bank.snap.hold.full_ticks)])
	ok(ups.size() > 1 and ups[-1].gain_db > ups[0].gain_db + 3.0 and ups[-1].pitch > ups[0].pitch + 0.15, "and it rises: %.1f to %.1f dB, pitch %.2f to %.2f" % [ups[0].gain_db, ups[-1].gain_db, ups[0].pitch, ups[-1].pitch])
	var end: Array = _ours(ac.consume(S, _event(S, 1, "charge_feint", "")))
	ok(end.size() == 1 and end[0].stop_group == "snaphold.1", "let go (charge_feint), it stops")
	var rh: Array = _ours(ac.consume(S, _event(S, 1, "charge_in_place", "heavy")))
	ok(rh.size() == 1 and rh[0].pitch < r0[0].pitch - 0.08, "a heavy one sits lower (pitch %.2f under %.2f)" % [rh[0].pitch if rh.size() == 1 else 0.0, r0[0].pitch])
	S.tick += 1
	S.fighters[1].stunTicks = 20
	var st: Array = _ours(ac.consume(S, []))
	ok(st.size() == 1 and st[0].stop_group == "snaphold.1", "stunned out of it, it stops")
	S.fighters[1].stunTicks = 0
	_ours(ac.consume(S, _event(S, 1, "charge_in_place", "light")))
	S.tick += 1
	var fly: Array = _ours(ac.consume(S, _event(S, 1, "charge_light", "charge")))
	ok(fly.size() == 1 and fly[0].stop_group == "snaphold.1", "flying in (the charge's own cue), it stops")
	ac.reset(41)
	ok(ac.snap._holds.is_empty() and ac.snap._darts.is_empty(), "a new match forgets it")
	ac.snap.cfg["enabled"] = false
	var none: Array = []
	for pair in [["snap_miss", "commit"], ["charge_in_place", "light"], ["charge_feint", ""]]:
		none.append_array(_ours(ac.consume(S, _event(S, 0, pair[0], pair[1]))))
	ok(none.is_empty(), "with the file's `enabled` false nothing plays")
	SimCore.dispose(S)


# ---- scripted snaps through the real sim (Encounter's snap_rules_check sets its pair the same way)

var _ac: AudioCues
var _line: Array = []       # [tick, cue] since _pair
var _events: Array = []     # [tick, kind, text, actor]


func _pair(dBh: float, more: Dictionary = {}, well: bool = true) -> SimState:
	var su: Dictionary = {"v2": [true, true], "intro": false}
	if well:
		su.merge({"well": true, "wellDraw": "off"}, true)
	else:
		su.merge({"well": false}, true)      # off means off: Orb's full state turns the well on in the data, and a setup that says nothing follows the data
	su.merge(more, true)
	var S := _match(41, su)
	_ac = AudioCues.new(bank)
	_ac.reset(41)
	for _k in range(5):
		_step(S, null, null)
	var A = S.fighters[0]
	var D = S.fighters[1]
	var x0: float = A.x
	var x1: float = SimWrap.wrap(x0 + dBh * BH)
	A.y = maxf(WorldTerrain.groundY(S, x0), WorldTerrain.groundY(S, x1)) + 900.0
	D.y = A.y
	D.x = x1
	for f in [A, D]:
		f.vx = 0.0
		f.vy = 0.0
		f.ki = 100.0
		f.hp = 100000.0
		f.rush = null
		f.state = "free"
		f.stunTicks = 0
	_step(S, null, null)
	_line.clear()
	_events.clear()
	return S


func _step(S: SimState, a, b) -> void:
	SimCore.step(S, [a if a != null else SimIntent.new(), b if b != null else SimIntent.new()])
	for e in S.out.fx:
		if String(e.type) == "cue":
			_events.append([S.tick, String(e.kind), String(e.text), int(e.actor)])
	for c in _ac.consume(S, S.out.fx):
		_line.append([S.tick, c])
	S.out.fx.clear()
	S.out.feed.clear()


func _in(press: String = "", mx: float = 0.0, held: String = "", dodge: bool = false) -> SimIntent:
	var i := SimIntent.new()
	i.light = press == "light"
	i.heavy = press == "heavy"
	i.lightHeld = press == "light" or held == "light"
	i.heavyHeld = press == "heavy" or held == "heavy"
	i.mx = mx
	i.dodge = dodge
	i.stanceMask = 8 if dodge else 0
	return i


func _heard(sound: String) -> Array:
	return _line.filter(func(p): return String(p[1].sound) == sound)


func _cue_tick(kind: String, actor: int = 0) -> int:
	for e in _events:
		if e[1] == kind and e[3] == actor:
			return e[0]
	return -1


## A press from dBh away, run to its end. move(S, t) is called on each tick of the rush (the rival's doing). Returns the tick of the
## press and the tick the rush began.
func _snap(S: SimState, press: String, move: Callable = Callable(), after: int = 40) -> Array:
	var A = S.fighters[0]
	_step(S, _in(press), null)
	var pressed: int = S.tick
	var rushed: int = pressed if A.rush != null and DirBands.pending(A) else -1
	var t: int = 0
	while DirBands.pending(A) and t < 90:
		if rushed >= 0 and move.is_valid():
			_step(S, _in("", 0.0, press), move.call(S, S.tick - rushed))
		else:
			_step(S, _in("", 0.0, press), null)
		if rushed < 0 and A.rush != null and DirBands.pending(A):
			rushed = S.tick
		t += 1
	for _k in range(after):
		_step(S, null, null)
	return [pressed, rushed]


func _drifter(bh_a_tick: float) -> Callable:
	return func(S: SimState, _t: int):
		var D = S.fighters[1]
		D.x = SimWrap.wrap(D.x + bh_a_tick * BH)
		return null


func _real() -> void:
	print("--- real snaps (the well on)")
	var go_pitch: Dictionary = {}
	for press in ["light", "heavy"]:
		var S := _pair(15.0)
		var r: Array = _snap(S, press)
		var go: Array = _heard("snap.go")
		var good: bool = go.size() == 1 and go[0][0] == r[1] and r[1] > r[0] and _heard("snap.miss").is_empty()
		ok(good, "a %s snap at 15 bh: one push-off, on tick %d when the dart leaves (pressed on %d), and no miss" % [press, r[1], r[0]])
		if go.size() == 1:
			go_pitch[press] = go[0][1].pitch
		var wh: Array = _heard("rush.whoosh")
		ok(wh.size() >= 1 and wh[0][0] == r[0], "the lunge's own whoosh is still at the press")
		_wav("snap-lands-" + press, S)
		SimCore.dispose(S)
	ok(go_pitch.size() == 2 and go_pitch.heavy < go_pitch.light - 0.08, "the heavy's push-off is lower (%.2f under %.2f)" % [go_pitch.get("heavy", 0.0), go_pitch.get("light", 0.0)])

	var S := _pair(15.0)
	_snap(S, "light", _drifter(2.5 / 8.0))
	_miss_row(S, "drift", "a rival who drifts away")
	_wav("snap-miss-drift", S)
	SimCore.dispose(S)

	S = _pair(15.0)
	_snap(S, "light", func(M: SimState, t: int):
		var D = M.fighters[1]
		if t >= 1:
			D.x = SimWrap.wrap(D.x + 1.2 * BH)
		return _in("", 0.0, "", t == 0))
	_miss_row(S, "commit", "a rival who dodges mid-flight")
	_wav("snap-miss-commit", S)
	SimCore.dispose(S)

	S = _pair(15.0)
	_snap(S, "light", func(M: SimState, _t: int):
		var D = M.fighters[1]
		D.vx = 6000.0
		D.x = SimWrap.wrap(D.x + 1.0 * BH)
		return _in("", 1.0))
	_miss_row(S, "escape", "a rival flying flat out")
	_wav("snap-miss-escape", S)
	SimCore.dispose(S)

	S = _pair(15.0)
	_step(S, _in("light"), null)
	DirBands.drop(S, S.fighters[0], "dropped by the check")
	for _k in range(40):
		_step(S, null, null)
	ok(_heard("snap.go").is_empty(), "dropped in its crouch, there is no push-off")
	SimCore.dispose(S)

	var hold: int = int(DirBands.data().charge.light.holdTicks)
	for release in ["stick", "button"]:
		S = _pair(10.0)
		_step(S, _in("", -1.0), null)
		_step(S, _in("light", -1.0), null)
		for _k in range(hold + 80):
			_step(S, _in("", -1.0, "light"), null)
		var held: Array = _heard("amb.snaphold")
		var started: int = _cue_tick("charge_in_place")
		ok(started > 0 and held.size() > 5 and held[0][0] == started and not held[0][1].update and _stops().is_empty(), "held away (%s case): the loop starts with charge_in_place (tick %d) and is still going %d ticks on" % [release, started, S.tick - started])
		var at: int = S.tick + 1
		if release == "stick":
			_step(S, _in("", 0.0, "light"), null)
		else:
			_step(S, _in("", -1.0), null)
		var st: Array = _stops()
		for _k in range(60):
			_step(S, _in("", 0.0, "light" if release == "stick" else ""), null)
		ok(st.size() == 1 and st[0][0] == at and _stops().size() == 1 and _heard("amb.snaphold").all(func(p): return p[0] < at), "%s: it stops on that tick (%d) and stays stopped" % ["the stick back, it flies in" if release == "stick" else "let go", at])
		ok(_heard("snap.go").is_empty() and _heard("snap.miss").is_empty(), "no push-off and no miss: a charge is not a snap")
		_wav("charge-held-then-" + ("flies" if release == "stick" else "lets-go"), S)
		SimCore.dispose(S)


func _stops() -> Array:
	return _line.filter(func(p): return String(p[1].stop_group) == "snaphold.0")


func _miss_row(S: SimState, why: String, who: String) -> void:
	var miss: Array = _heard("snap.miss")
	var said: Array = _events.filter(func(e): return e[1] == "snap_miss")
	var good: bool = said.size() == 1 and said[0][2] == why and miss.size() == 1 and miss[0][0] == said[0][0] and absf(miss[0][1].pitch - float(bank.snap.miss[why].pitch)) < 0.1
	ok(good, "%s: the sim says snap_miss \"%s\" and the brake sounds on that tick (said %s, %d brake)" % [who, why, str(said.map(func(e): return e[2])), miss.size()])
	ok(_heard("snap.go").size() == 1, "%s: one push-off before it" % who)


func _off() -> void:
	print("--- the well off")
	var runs: Array = []
	# the well off with the sounds on and off, and (as Orb plays) the well on with the sounds switched off: none of them in any
	for arm in [[true, false], [false, false], [false, true]]:
		var on: bool = arm[0]
		var S := _pair(10.0, {}, arm[1])
		_ac.snap.cfg["enabled"] = on
		_snap(S, "light")
		_step(S, _in("", -1.0), null)
		_step(S, _in("light", -1.0), null)
		for _k in range(80):
			_step(S, _in("", -1.0, "light"), null)
		if not arm[1]:
			runs.append(_line.map(func(p): return "%d %s %s %.3f %.3f" % [p[0], p[1].sound, p[1].stop_group, p[1].gain_db, p[1].pitch]))
		ok(_ours(_line.map(func(p): return p[1])).is_empty(), "the well %s, the snap's sounds %s: none of them" % ["on" if arm[1] else "off", "on" if on else "switched off"])
		SimCore.dispose(S)
	ok(runs[0] == runs[1] and runs[0].size() > 0, "and the match sounds the same with them on or off (%d cues either way)" % runs[0].size())


func _computer() -> void:
	print("--- the computer against itself, the well on")
	var n: Dictionary = {"snaps": 0, "go": 0, "miss": 0, "said": 0, "hold": 0, "held_said": 0, "left": 0}
	var same: bool = true
	# eight seeds: in Orb's state three seeds flew no snap at all (the computer snaps rarely), and the row needs one to mean anything
	for sd in [5101, 5102, 5103, 5104, 5105, 5106, 5107, 5108]:
		var S := _match(sd, {"v2": [true, true], "intro": false, "well": true, "wellDraw": "off"}, true)
		var Q: SimState = _match(sd, {"v2": [true, true], "intro": false, "well": true, "wellDraw": "off"}, true) if sd == 5101 else null      # a twin that nothing listens to
		var ac := AudioCues.new(bank)
		ac.reset(sd)
		var seen: Dictionary = {}
		for _t in range(7200):
			if S.game.ko != null:
				break
			SimCore.step(S, [SimIntent.new(), SimIntent.new()])
			if Q != null:
				SimCore.step(Q, [SimIntent.new(), SimIntent.new()])
			for e in S.out.fx:
				if String(e.type) == "cue":
					if String(e.kind) == "snap_miss":
						n.said += 1
					elif String(e.kind) == "charge_in_place":
						n.held_said += 1
			for c in ac.consume(S, S.out.fx):
				if c.sound == "snap.go":
					n.go += 1
				elif c.sound == "snap.miss":
					n.miss += 1
				elif c.sound == "amb.snaphold" and not c.update:
					n.hold += 1
			for i in range(2):
				var f = S.fighters[i]
				var d: Array = f.act.dirI
				var flying: bool = d.size() > DirInterrupt.APPR_WIND and d[DirInterrupt.APPR_LEFT] > 0 and d[DirInterrupt.APPR_WIND] <= 0 and (d[DirInterrupt.APPR_REQ] & ac.snap.snap_bit) != 0 and f.rush != null
				if flying and not seen.get(i, false):
					n.snaps += 1
				seen[i] = flying
			S.out.fx.clear()
			S.out.feed.clear()
			if Q != null:
				Q.out.fx.clear()
				Q.out.feed.clear()
				if S.tick % 600 == 0 and SimHash.stateHash(S).gameplay != SimHash.stateHash(Q).gameplay:
					same = false
		if Q != null and SimHash.stateHash(S).gameplay != SimHash.stateHash(Q).gameplay:
			same = false
		n.left += ac.snap._darts.size()
		SimCore.dispose(S)
		if Q != null:
			SimCore.dispose(Q)
	print("     %d snaps flown, %d push-offs, %d misses said, %d brakes, %d held charges said, %d loops" % [n.snaps, n.go, n.said, n.miss, n.held_said, n.hold])
	ok(n.snaps > 0 and n.go == n.snaps, "every snap that leaves has its push-off, and nothing else does")
	ok(n.miss == n.said and n.hold == n.held_said, "every miss and every held charge the sim says is heard")
	ok(same, "the sim's state is the same with the sound read or not")


func _voices() -> void:
	print("--- the players")
	var v := AudioVoices.new(bank)
	root.add_child(v)
	await process_frame
	var S := _match(41, {"v2": [true, true], "intro": false})
	var ac := AudioCues.new(bank)
	ac.reset(41)
	var x: float = S.fighters[0].x
	var miss: Array = _ours(ac.consume(S, _event(S, 0, "snap_miss", "commit")))
	ok(miss.size() == 1 and v.play(miss[0], x, 0.45), "the brake takes a voice")
	var start: Array = _ours(ac.consume(S, _event(S, 0, "charge_in_place", "light")))
	ok(start.size() == 1 and v.play(start[0], x, 0.45), "the held charge's loop takes a voice")
	var up: Array = []
	for t in range(int(bank.snap.hold.update_every)):
		S.tick += 1
		up.append_array(_ours(ac.consume(S, [])))
	ok(up.size() == 1 and v.play(up[0], x, 0.45), "its update moves that voice")
	var stop: Array = _ours(ac.consume(S, _event(S, 0, "charge_feint", "")))
	ok(stop.size() == 1 and v.play(stop[0], x, 0.45), "and its stop fades it")
	SimCore.dispose(S)
	v.queue_free()
	await process_frame


# ---- a scripted moment as a WAV: what was heard, mixed at the game's level (the limiter's +5 dB), no distance and no pan

func _wav(name: String, S: SimState) -> void:
	if out_dir == "" or _line.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(out_dir)
	var first: int = _line[0][0]
	var last: int = _line[-1][0]
	var total: float = float(last - first) / 60.0 + 1.0
	var mix := PackedFloat32Array()
	mix.resize(int(total * RATE))
	var loops: Dictionary = {}
	for p in _line:
		var at: float = float(int(p[0]) - first) / 60.0
		var c = p[1]
		if c.sound == "" and c.stop_group != "":
			if loops.has(c.stop_group) and loops[c.stop_group].end < 0.0:
				loops[c.stop_group].end = at
				loops[c.stop_group].fade = float(c.fade_ms) * 0.001
		elif c.loop and c.update:
			if loops.has(c.group):
				loops[c.group].keys.append([at, c.gain_db, c.pitch])
		elif c.loop:
			loops[c.group] = {"at": at, "sound": c.sound, "keys": [[at, c.gain_db, c.pitch]], "end": -1.0, "fade": 0.05}
		elif c.sound != "" and bank.has_sound(c.sound) and not c.update and not c.feed:
			var src: PackedFloat32Array = bank.buffer(c.sound, c.variant)
			var step: float = float(bank.rate_of(c.sound)) * c.pitch / float(RATE)
			var g: float = AudioDsp.db_to_lin(c.gain_db + 5.0)
			var i: int = int(at * RATE)
			var q: float = 0.0
			while i < mix.size() and q < float(src.size() - 1):
				mix[i] += lerpf(src[int(q)], src[int(q) + 1], q - floorf(q)) * g
				q += step
				i += 1
	for group in loops:
		var L: Dictionary = loops[group]
		var src: PackedFloat32Array = bank.buffer(L.sound, 0)
		var end: float = L.end if L.end >= 0.0 else total
		var i: int = int(float(L.at) * RATE)
		var q: float = 0.0
		var k: int = 0
		while i < mix.size() and float(i) / RATE < end + float(L.fade):
			var t: float = float(i) / RATE
			while k + 1 < L.keys.size() and float(L.keys[k + 1][0]) <= t:
				k += 1
			var gain: float = AudioDsp.db_to_lin(float(L.keys[k][1]) + 5.0) * clampf(1.0 - (t - end) / float(L.fade), 0.0, 1.0) * clampf((t - float(L.at)) / 0.1, 0.0, 1.0)
			mix[i] += src[int(q) % src.size()] * gain
			q += float(bank.rate_of(L.sound)) * float(L.keys[k][2]) / float(RATE)
			i += 1
	var peak: float = linear_to_db(maxf(AudioDsp.peak(mix), 1e-6))
	for i in range(mix.size()):
		mix[i] = clampf(mix[i], -0.89, 0.89)
	var path: String = "%s/%s.wav" % [out_dir, name]
	var err: int = AudioDsp.to_wav(mix, RATE).save_to_wav(path)
	print("     wrote %s.wav: %.1f s, peak %.1f dB, error %d" % [name, total, peak, err])
