extends "res://docs/combat/runs/the-throw/seeker.gd"
## Makes a recording for testing throw_reader.gd, with counts of its own to hold the reader to. A scripted player (Combat's seeker: right stick
## toward whenever the rival is near and on the ground, held to the top) against the computer, recorded from its inputs alone, so it replays.
##   bash tools/godot-run.sh --path <tree> --headless --script res://qa/godot/throw_record.gd -- --out=<folder outside the repo> [--n=2] [--tier=3] [--low=2] [--cap=180]
## --low: let go once he is at or under this many body heights (2 gives holds that go across at 1 to 2 bh). No staging: the tier is the match's own
## training start, and nothing is written into a fighter. Each TRUTH line is read off the match as it is played, without the reader's code.

var rec: SimReplay = null
var last: SimIntent = null   # what the pad gave the sim on the latest tick


func _step(S: SimState) -> void:
	hub.set_humans(true, false)
	hub.set_struggle(0, SimDir.inStruggle(S, S.fighters[0]))
	var its: Array = [hub.intent(0), null]
	var pausing: bool = S.pause.left > 0
	var ran: int = S.tick
	last = its[0]
	rec.step(its)
	if S.tick != ran:
		hub.consumed()
	elif pausing:
		if S.pause.left > 0:
			hub.drop_edges()
		else:
			hub.resume()
	hub.on_events(S.out.fx)


func _see(S: SimState) -> Array:
	var o = S.fighters[1]
	return [snappedf((o.y - WorldTerrain.groundY(S, o.x, o.z)) / BH, 0.01), WorldTerrain.seaAt(S, o.x)]


## The truth of the slide, printed a second after a throw along the ground.
func _slid(m: int, w: Dictionary, slid: bool) -> void:
	print("SLID match=%d tick=%d slope=%.0f slid=%s" % [m, w.tick, w.slope, str(slid)])


func _truth(m: int, h: Dictionary, went: String) -> void:
	print("TRUTH match=%d tick=%d tier=%d up_release=%.2f up_landing=%s sea=%s went=%s" % [m, h.rel, h.tier, h.r[0], "-" if h.l.is_empty() else "%.2f" % h.l[0], str(bool(h.r[1]) or (not h.l.is_empty() and bool(h.l[1]))), went])


func _init() -> void:
	low = float(_arg("low", "2"))
	reach = float(_arg("reach", "4"))
	fight = true
	var tier: int = int(_arg("tier", "3"))
	var out_dir: String = _arg("out", "")
	if out_dir == "":
		print("THROWREC: no --out folder")
		quit(2)
		return
	SimInputData.load_and_apply()
	for m in range(1, int(_arg("n", "2")) + 1):
		var seed_: int = int(_arg("seed", "101")) + m - 1
		hub = SimInputHub.new()
		var su: Dictionary = hub.setup()
		for kv in [["horde", false], ["intro", false], ["planet", 7], ["touch", 3], ["planetGen", 3], ["planetSize", "medium"], ["aiLevel", "medium"], ["startTier", tier]]:
			su[kv[0]] = kv[1]
		var S: SimState = SimCore.createSim()
		rec = SimReplay.recorder(S, seed_, {"p1": false, "p2": true}, su)
		hub.set_pad_has_right_stick(0, true)
		hub.pad_button(0, "west", true)
		hub.pad_button(0, "west", false)
		a = null
		next_at = 30
		flick_to = -1
		lb = false
		was = false
		gone_for = 999
		rng.seed = seed_ * 7919 + 13
		var h: Dictionary = {}    # the full hold under way
		var mins: Dictionary = {}
		var full: bool = false    # the player's hold is at the top
		var watch: Array = []     # throws along the ground inside their second
		for t in range(int(float(_arg("cap", "180")) * 60.0)):
			_drive(S, t)
			var seen: Array = _see(S)
			if a != null and int(a.up) < 0:   # (only while this try is still holding: a later flick's release is not its release)
				full = bool(a.top)
			var foeUp: float = _up(S, S.fighters[1])
			var me0 = S.fighters[0]
			var foe0 = S.fighters[1]
			var way0: float = 1.0 if SimWrap.sdx(me0.x, foe0.x) >= 0.0 else -1.0
			var slope0: float = rad_to_deg(atan((WorldTerrain.groundY(S, SimWrap.wrap(foe0.x + way0 * 2.0 * BH), foe0.z) - WorldTerrain.groundY(S, foe0.x, foe0.z)) / (2.0 * BH)))
			_step(S)
			_read(S, t, foeUp)
			if S.game.ko == null:
				mins[int(S.fighters[0].tier)] = int(mins.get(int(S.fighters[0].tier), 0)) + 1
			if full and last != null and last.rsRelease:
				full = false
				if not h.is_empty():
					_truth(m, h, "nothing")
				h = {"rel": t, "tier": int(S.fighters[0].tier), "r": seen, "l": []}
			var fam: String = ""
			var plan: String = ""
			for e in S.out.fx:
				if e.type == "cue" and str(e.kind) == "stick_full_send" and int(e.actor) == 0 and str(e.text) == "toward":
					fam = str(e.source)
				elif e.type == "launch_plan" and int(e.target) == 1:
					plan = str(e.chosen)
			if fam != "":
				if h.is_empty():
					h = {"rel": t, "tier": int(S.fighters[0].tier), "r": seen, "l": []}
				h.l = seen
				var went: String = "building" if (plan.contains("BUILDING") or plan.contains("ROOF")) else ("along" if fam == "throw" else "across")
				_truth(m, h, went)
				if went == "along":
					watch.append({"sent": t, "tick": h.rel, "slope": slope0})
				h = {}
			elif not h.is_empty() and t - int(h.rel) > 240:
				_truth(m, h, "nothing")
				h = {}
			for w in watch.duplicate():
				if t > int(w.sent) and (S.fighters[1].slide > 0.0 or t - int(w.sent) >= 60):
					_slid(m, w, S.fighters[1].slide > 0.0)
					watch.erase(w)
			S.out.fx.clear()
			S.out.feed.clear()
			if S.game.ko != null:
				break
		if not h.is_empty():
			_truth(m, h, "nothing")
		var path: String = out_dir.path_join("throw-rec-%d.json" % m)
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string(JSON.stringify({"replay": rec.finish()}))
		file.close()
		var said: PackedStringArray = []
		for k in mins:
			said.append("tier %d %.2f" % [k, int(mins[k]) / 3600.0])
		print("REC match=%d seed=%d ticks=%d minutes: %s" % [m, seed_, rec.replay.ticks, ", ".join(said)])
		SimCore.dispose(S)
	quit(0)
