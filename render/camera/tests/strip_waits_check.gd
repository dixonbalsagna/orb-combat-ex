extends SceneTree
## strip-waits (docs/camera/pending/strip-waits; pieces.stripWaits in data/camera/swing.json, off): after a beam struggle no strip is in the picture until the
## thrown one's flight is over. Needs Orb's state (struggle_burst: the struggle that runs out of time throws its loser).
##   tools/godot-run.sh --headless --path . --script res://render/camera/tests/strip_waits_check.gd [-- --today]
## Two cameras on the same struggle: with it, and today's. --today: today's twice: the first row must fail. The struggle is staged as struggle_burst_check
## stages it: the pair put in place, its clash begun by the game's own code, the point set near one of them for the last window.
## Every strip asked for is printed with what became of it: that's how a plain win of today's keeps it away, or doesn't.

const VW := 1280.0
const VH := 720.0
const BH := 75.0
var failed := 0
var today := false


func _init() -> void:
	today = OS.get_cmdline_user_args().has("--today")
	var sum: Array = [0, 0, 0, 0, 0]   # flights, ticks of them, a strip in the picture with it, today's, strips after the flight with it
	var kos: Array = [0, 0, 0, 0, 0, 0, 0]   # the same for the struggles whose loser is on the brink: the winner's finisher knocks out after the blast; then knockouts, their strips with it, today's
	var fed: Array = [0, 0, 0, 0, 0, 0, 0]   # the same with a knockout told to the cameras ten ticks after the blast (no blast of the game's own knocks out)
	for mid in [0.75, 0.25]:
		for dx in [8.0, 16.0]:
			_play(mid, dx, 1.0, kos, "finisher")
			_play(mid, dx, 1.0, fed, "told")
	for mid in [0.75, 0.25, 0.97, 0.03]:   # who wins, and by how much
		for dx in [8.0, 16.0]:
			for tier in [1.0, 3.0]:
				_play(mid, dx, tier, sum)
	ok(sum[0] >= 8 and sum[1] > 200 and sum[2] == 0, "from the blast until the thrown one is down no strip is in the picture: on %d of %d ticks of %d flights (at least 8 flights asked; today on %d)" % [sum[2], sum[1], sum[0], sum[3]])
	ok(sum[3] > 0, "(control) today's strip is in the picture on %d of those ticks" % sum[3])
	ok(kos[5] >= 2 and kos[2] == 0 and kos[3] > 0 and kos[6] == kos[4] and kos[4] > 0, "the finisher after the blast knocks out: %d knockouts (at least 2 asked); a strip in the picture before the loser is down or in the finisher on %d of %d ticks (today on %d); the knockout's own strip came in %d (as often as today's: %d)" % [kos[5], kos[2], kos[1], kos[3], kos[4], kos[6]])
	ok(fed[0] >= 2 and fed[2] == 0 and fed[3] > 0 and fed[4] == fed[0], "a knockout told during the flight: a strip in the picture before the landing on %d of %d ticks of %d flights (at least 2 asked; today on %d), and the knockout's came after it in %d" % [fed[2], fed[1], fed[0], fed[3], fed[4]])
	print("AFTER the flight, a second and a half long: the strip came up in %d of %d" % [sum[4], sum[0]])
	print("strip_waits_check: %s" % ("4 checks passed" if failed == 0 else "%d of 4 FAILED" % failed))
	quit(1 if failed > 0 else 0)


func ok(c: bool, what: String) -> void:
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _rig(S: SimState, on: bool) -> SplitRig:
	RenderTileGround.on = true   # (as main.gd sets it before it builds its camera)
	var r := SplitRig.new()
	r.swing_view = CamPlaces.piece("swingView") and RenderTileGround.on
	r.peak_launch = CamPlaces.piece("peakLaunch") and RenderTileGround.on
	r.curve = r.curve and RenderTileGround.on
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.strip_waits = on
	r.stw_tell = true
	r.reset(S, VW, VH)
	return r


func _play(mid: float, dx: float, tier: float, sum: Array, ko: String = "") -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"intro": false, "v2": [true, true], "horde": false})
	var A = S.fighters[0]
	var D = S.fighters[1]
	for _k in range(5):
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
	D.x = SimWrap.wrap(A.x + dx * BH)
	A.y = maxf(WorldTerrain.groundY(S, A.x, A.z), WorldTerrain.groundY(S, D.x, D.z)) + 4.0 * BH
	D.y = A.y
	for f in S.fighters:
		f.ai = null
		f.ki = 100.0
		f.hp = 100000.0
		f.tier = tier
		f.vx = 0.0
		f.vy = 0.0
	if ko == "finisher":   # (open on the brink, as struggle_burst_check puts a loser there; the rallies used up take the chance to hold on)
		var L = D if mid > 0.5 else A
		L.rallies = 20
		L.wear[SimWounds.CORE] = int(L.wd.stageAt[2])
		SimWounds.updateStages(S, L)
		L.brinkOpen = true
		L.brinkEx = -5
	var knocked := -1
	var own: Array = [0, 0]   # the knockout's own strip was in the picture, with it and today
	var rs: Array = [_rig(S, not today), _rig(S, false)]
	var ex = DirExchange.newEx(A, D, "sig")
	A.state = "locked"
	D.state = "locked"
	DirExchange.install(S, ex)
	DirBeam.startClash(S, ex, "", 0.0)
	var name_: String = "%s wins, point at %.2f, %.0f bh apart, tier %.0f" % ["one" if mid > 0.5 else "two", mid, dx, tier]
	var ended := -1
	var how := ""
	var flying := -1
	var down := -1
	var seen: Array = [0, 0]
	var after := 0
	for t in range(1000):
		if t == 60:   # (sixty ticks for the cameras to come to the struggle's own picture; then the last tick of its last window is next)
			var rb = DirBeam._struggleBeat(ex)
			if rb == null or S.game.clash == null:
				break
			rb.args.bs.mid = mid
			S.game.clash.mid = mid
			rb.args.bs.t0 = ex.t - float(int(DirBeam._bs().pulses) * int(DirBeam._bs().pulseTicks) + int(DirBeam._bs().surgeTicks) - 1) / 60.0
		S.out.fx.clear()
		SimCore.step(S, [SimIntent.new(), SimIntent.new()])
		var ev: Array = S.out.fx.duplicate()
		if ko == "told" and ended >= 0 and t == ended + 10:
			ev.append({"type": "ko", "kind": "", "text": "", "winner": 0 if mid > 0.5 else 1})
			knocked = t
		for r in rs:
			r.step(S, VW, VH, ev)
		for e in ev:
			if e.type == "ko" and knocked < 0:
				knocked = t
			if e.type == "cue" and String(e.kind) == "beam_end" and ended < 0:
				ended = t
				how = "%s %s" % [String(e.text), String(e.source)]
		if ended < 0:
			continue
		if flying < 0:
			for i in range(2):
				if S.fighters[i].state == "launched":
					flying = i
		if flying >= 0 and down < 0 and S.fighters[flying].state != "launched":
			down = t
		var shows: Array = [not (rs[0].current().panel as Dictionary).is_empty(), not (rs[1].current().panel as Dictionary).is_empty()]
		for i in range(2):
			if shows[i] and String(rs[i].current().panel.kind) == "ko":
				own[i] = 1
		if down < 0 and (flying >= 0 or t < ended + CamParams.STW_START):
			sum[1] += 1
			for i in range(2):
				seen[i] += int(shows[i])
		elif down >= 0 and t <= maxi(ended + CamParams.STW_MOST, down) + 60:
			after = maxi(after, int(shows[0]))
		if down >= 0 and t > (down if ko != "finisher" else knocked if knocked >= 0 else 1000) + 60:
			break
	sum[0] += int(flying >= 0)
	sum[2] += seen[0]
	sum[3] += seen[1]
	if ko == "":
		sum[4] += int(flying >= 0 and after > 0)
	else:
		sum[4] += own[0]
		sum[5] += int(knocked >= 0)
		sum[6] += own[1]
	print("STRUGGLE %s%s: ended at tick %d (%s), %s flew, over %d ticks after; a strip over it on %d ticks with it, %d today; one after it: %s" % ["" if ko == "" else "KNOCKOUT %s, at tick %d, its strip with it %d, today %d: " % [ko, knocked, own[0], own[1]], name_, ended, how, ["nobody", "one", "two"][flying + 1], down - ended if down >= 0 else -1, seen[0], seen[1], "yes" if after > 0 else "no"])
	for i in range(2):
		for s in rs[i].stw_said:
			print("    %s: tick %d, %s for fighter %d: %s" % ["with it" if i == 0 else "today", s[0], s[1], s[2] + 1, s[3]])
	SimCore.dispose(S)
