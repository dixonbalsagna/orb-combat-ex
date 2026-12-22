extends SceneTree
## GB-034 probe (scratch): replays a save as qa/godot/trace_replay.gd does, prints every building_hit and one body's path.
## After "--": <file.json> <from tick> <to tick> <body index> [rewind tick]: with a rewind tick, a snapshot is taken there and the run to
## <to tick> is played twice; the two state hashes are printed.

func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var path: String = args[0]
	var t0: int = int(args[1])
	var t1: int = int(args[2])
	var who: int = int(args[3])
	SimInputData.load_and_apply()
	var f := FileAccess.open(path, FileAccess.READ)
	var rp = JSON.parse_string(f.get_as_text())
	if rp.has("replay"):
		rp = rp.replay
	var packed: Array = []
	for inp in rp.inputs:
		var it = null
		var p: int = SimReplay.join(inp[2], inp[3])
		if p != -1:
			it = SimIntent.unpack(p)
			if inp.size() == 5 and it != null:
				SimIntent.unpack2(int(inp[4]), it)
		packed.append(it)
	var S := SimCore.createSim()
	SimCore.newMatch(S, int(rp.seed), rp.ai, rp.get("setup", {}))
	var cur: Array = []
	cur.resize(SimStage.slotCount(S))
	var ii: int = 0
	var ti: int = 0
	var events: int = 0
	var meetings: int = 0
	var last: Dictionary = {}
	var kinds: Dictionary = {}
	var stop: int = int(rp.ticks) if t1 < 0 else mini(int(rp.ticks), t1 + 1)
	print("GB seed=%d ticks=%d meetOn=%s depthOn=%s" % [int(rp.seed), int(rp.ticks), str(S.meetOn), str(S.depthOn)])
	var back: int = int(args[4]) if args.size() > 4 else -1
	var snap = null
	var at: Array = []
	var h1: String = ""
	var held1: int = 0
	var t: int = 0
	while t < stop:
		if t == back and snap == null:
			snap = NetSnapshot.take(S)
			at = [ii, ti, cur.duplicate()]
		while ti < rp.toggles.size() and int(rp.toggles[ti][0]) == t:
			SimCore.toggleAI(S, int(rp.toggles[ti][1]))
			ti += 1
		while ii < rp.inputs.size() and int(rp.inputs[ii][0]) == t:
			cur[int(rp.inputs[ii][1])] = packed[ii]
			ii += 1
		var hp0: PackedFloat64Array = S.hold.hp.duplicate()
		var tk0: PackedFloat64Array = S.hold.taken.duplicate()
		SimCore.step(S, cur)
		for e in S.out.fx:
			if e.type != "building_hit":
				continue
			events += 1
			var key: String = "%d:%d" % [int(e.actor), int(e.b)]
			if not last.has(key) or t - int(last[key]) > 30:
				meetings += 1
			last[key] = t
			kinds[e.text] = int(kinds.get(e.text, 0)) + 1
			if e.text != "":
				var bi: int = int(e.b)
				var bd = S.buildings[bi]
				print("GB loss t=%d body=%d b=%d cls=%d out=%s ratio=%.4f lost=%.5f mass=%.4f hp0=%.2f hp1=%.2f max=%.2f taken=%.5f alive=%d sends=%d st=%s reb=%d" % [t, int(e.actor), bi, WorldBrunt.strengthClass(bd), e.text, e.amount, bd.taken - tk0[bi], WorldBrunt.massOf(bd), hp0[bi], bd.hp, bd.maxhp, bd.taken, 1 if bd.alive else 0, -1 if S.fighters[int(e.actor)].jug == null else S.fighters[int(e.actor)].jug.sends, S.fighters[int(e.actor)].state, -1 if S.fighters[int(e.actor)].jug == null else S.fighters[int(e.actor)].jug.rebounds])
			print("GB hit t=%d body=%d building=%d %s side=%s k=%.1f spd=%.1f out=%.1f x=%.3f y=%.3f z=%.3f" % [t, int(e.actor), int(e.b), e.text, str(e.side), e.k, e.spd, e.spdOut, e.x, e.y, e.z])
		if t >= t0 and t <= t1 and who < S.fighters.size():
			var g = S.fighters[who]
			var j = g.jug
			var more: String = ""
			if j != null and g.state == "juggled":
				more = " jug ph=%d v=(%.2f,%.2f,%.2f) k=%.2f tau=%.4f reb=%d hold=%d passed=%d" % [j.phase, j.vx, j.vy, j.vz, j.k, j.tau, j.rebounds, j.hold, j.passed.size()]
			print("GB body t=%d %s x=%.5f y=%.4f z=%.5f v=(%.2f,%.2f) spin=%.2f%s" % [t, g.state, g.x, g.y, g.z, g.vx, g.vy, g.spin, more])
		S.out.fx.clear()
		S.out.feed.clear()
		t += 1
		if t == stop and snap != null:
			if h1 == "":
				h1 = str(SimHash.stateHash(S).gameplay)
				held1 = events
				NetSnapshot.restore(S, snap)
				ii = at[0]
				ti = at[1]
				cur = at[2].duplicate()
				t = back
				print("GB rewound to t=%d" % back)
			else:
				print("GB rewind %s: %s then %s (%d events in the run again)" % ["SAME" if h1 == str(SimHash.stateHash(S).gameplay) else "DIFFERS", h1, str(SimHash.stateHash(S).gameplay), events - held1])
	print("GB total events=%d meetings=%d %s ticks_run=%d hash=%s" % [events, meetings, JSON.stringify(kinds), stop, str(SimHash.stateHash(S).gameplay)])
	quit()
