extends SceneTree
## The partner inset, read by numbers (Camera, 2026-12-20; docs/camera/partner-inset-plan.md). A reading, not a check: it passes nothing.
## A two-seat Pile-On with the juggle on (horde_check's T41 setup and its pad _t41pad), the seats' health and ki kept full only above a fifth
## (so a partner can run low and come back), Reduce flashing on, 1280 by 720, Orb's state; two rigs on the one sim as two PCs (net_seat 0 and 1)
## and a third as local split play (net_seat -1), all with partnerInset on.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/partner_inset_read.gd -- [--from=1 --to=9 --ticks=3600 --mode=all]
## Reads, for each player: insets a minute by kind and seconds of inset a minute; insets inside their waits; ticks the strip covered a fighter of
## their fight; insets opened on a moment already in their picture; insets opened while they were busy; the partner's knock-outs off their
## screen, while not busy, with no inset; and the local rig's insets (0).
const VW: float = 1280.0
const VH: float = 720.0


func _rig(S: SimState, seat: int, mode: String) -> SplitRig:
	var r := SplitRig.new()
	r.swing_view = CamPlaces.piece("swingView")
	r.peak_launch = CamPlaces.piece("peakLaunch")
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.partner_inset = true
	r.inset_mode = mode
	r.net_seat = seat
	r.test_human_slot = seat if seat >= 0 else -2
	r.reset(S, VW, VH)
	return r


func _pad(S, s: int, t: int, mem: Dictionary) -> SimIntent:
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
		if f.out or f.hd == null or not ((f.hd.phase >= 1 and f.hd.phase <= 5) or DirHorde._jugOk(f)):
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


## A fighter of seat s's fight (s, or a pack body within the lunge's reach) under the strip's rect, on the frame.
func _covers(S: SimState, fr: SplitFrame, s: int, rect: Rect2) -> bool:
	var me = S.fighters[s]
	var reach: float = DirHorde.lungeReach(S)
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if f.out or (k < SimHorde.seats and k != s) or (k >= SimHorde.seats and DirBands.dist(me, f) > reach):
			continue
		for pane in range(2):
			if not fr.shows(pane):
				continue
			var feet: Vector2 = fr.screen_pos(pane, f.x, f.y, float(f.z))
			var head: Vector2 = fr.screen_pos(pane, f.x, f.y + CamParams.BODY_H, float(f.z))
			var fh: float = absf(feet.y - head.y)
			if Rect2(feet.x - fh * 0.4, minf(head.y, feet.y), fh * 0.8, fh).intersects(rect):
				return true
	return false


func _seen(fr: SplitFrame, f) -> bool:
	for pane in range(2):
		if fr.shows(pane) and DrawnPlace.shown(fr, pane, DrawnPlace.at(fr, pane, f.x, f.y, float(f.z), CamParams.CHEST)):
			return true
	return false


func _initialize() -> void:
	var o := {"from": 1, "to": 9, "ticks": 3600}
	var mode: String = "all"
	var hurt: bool = OS.get_cmdline_user_args().has("--hurt")   # player two isn't topped up and is brought to a tenth every 15 s: their knock-outs, last stand and low moments happen
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
		for k in o:
			if a.begins_with("--%s=" % k):
				o[k] = int(a.split("=")[1])
	var R: Array = []
	for i in range(3):
		R.append({"min": 0.0, "n": {}, "secs": 0.0, "gap_bad": 0, "cover": 0, "seen_open": 0, "busy_open": 0, "ko_missed": 0, "ko_off": 0, "cuts": 0})
	for sd in range(o.from, o.to):
		var su: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true], "juggle": true}
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, su)
		var rigs: Array = [_rig(S, 0, mode), _rig(S, 1, mode), _rig(S, -1, mode)]
		var mem: Dictionary = {}
		var nlog: Array = [0, 0, 0]
		var ko_t: Array = []   # [tick, seat knocked out, was off the other's screen and the other not busy]
		var ticks: int = 0
		for t in range(o.ticks):
			for q in range(2):
				if hurt and q == 1:
					S.fighters[q].ki = 100.0
					if t % 900 == 300 and not S.fighters[q].out:
						S.fighters[q].hp = 0.1 * S.fighters[q].maxhp   # (every 15 s player two is brought low, so the stakes rows happen)
					continue
				if S.fighters[q].hp > 0.2 * S.fighters[q].maxhp:
					S.fighters[q].hp = S.fighters[q].maxhp
				S.fighters[q].ki = 100.0
			SimCore.step(S, [_pad(S, 0, t, mem), _pad(S, 1, t, mem), null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			ticks += 1
			for i in range(3):
				var rig: SplitRig = rigs[i]
				var busy_before: bool = i < 2 and rig._pi_busy(S, S.fighters[i])
				rig.step(S, VW, VH, ev.duplicate())
				var fr: SplitFrame = rig.current()
				var r: Dictionary = R[i]
				if rig.inset_log.size() > nlog[i]:
					for e in rig.inset_log.slice(nlog[i]):
						r.n[e[1]] = int(r.n.get(e[1], 0)) + 1
						if busy_before:
							r.busy_open += 1
						var P = S.fighters[1 - i] if i < 2 else null
						if P != null and _seen(fr, P) and String(e[2]) != "clash":
							r.seen_open += 1
							print("  SEEN seat %d seed %d tick %d row %s" % [i, sd, S.tick, String(e[2])])
					nlog[i] = rig.inset_log.size()
				var pn: Dictionary = fr.panel if fr.panel is Dictionary else {}
				if i < 2 and not pn.is_empty() and String(pn.get("kind", "")) == "partner" and float(pn.get("open", 0.0)) > 0.01:
					r.secs += 1.0 / 60.0
					if _covers(S, fr, i, Rect2(pn["rect"])):
						r.cover += 1
						print("  COVER seat %d seed %d tick %d row %s t %.2f dur %.2f why %s open %.2f band %d end %d solo %s sep %.2f" % [i, sd, S.tick, str(rig._pn.get("row", "")), float(rig._pn.get("t", 0.0)), float(rig._pn.get("dur", 0.0)), str(rig._pn.get("why", "")), float(pn.get("open", 0.0)), int(pn.get("band", -1)), int(pn.get("end", 0)), rig.solo_kind, fr.sep])
				if i < 2:
					for e in ev:
						if String(e.type) == "cue" and String(e.kind) == "horde_down" and int(e.actor) == 1 - i:
							var off: bool = not _seen(fr, S.fighters[1 - i]) and not rig._pi_busy(S, S.fighters[i])
							if off:
								r.ko_off += 1
								ko_t.append([S.tick, i, rig.inset_log.size()])
			if S.horde.over != 0:
				break
		# a knock-out with no inset within a second of it
		for k in ko_t:
			var rig: SplitRig = rigs[int(k[1])]
			var hit: bool = false
			for e in rig.inset_log.slice(maxi(0, int(k[2]) - 1)):
				if String(e[2]) == "ko":
					hit = true
			if not hit:
				R[int(k[1])].ko_missed += 1
		for i in range(3):
			R[i].min += float(ticks) / 3600.0
			R[i].cuts += rigs[i].inset_cuts
			# the waits, from the log
			var lg: Array = rigs[i].inset_log
			var last: Dictionary = {}
			for e in lg:
				var tt: float = float(e[0])
				var kd: String = String(e[1])
				var bad: bool = false
				if kd == "stakes":
					bad = tt - float(last.get("stakes", -1e9)) < CamParams.PINSET_GAP_STAKES - 1e-6
				else:
					bad = tt - float(last.get("any", -1e9)) < CamParams.PINSET_GAP_ANY - 1e-6
					if kd == "awesome":
						bad = bad or tt - float(last.get("awesome", -1e9)) < CamParams.PINSET_GAP_AWESOME - 1e-6
					else:
						bad = bad or tt - maxf(float(last.get("show-off", -1e9)), float(last.get("awesome", -1e9))) < CamParams.PINSET_GAP_SHOWOFF - 1e-6
					last["any"] = tt
				last[kd] = tt
				R[i].gap_bad += 1 if bad else 0
	print("partner inset read: two seats on the T41 pad, juggle on, seeds %d to %d, %d ticks each, mode %s, Reduce flashing on%s" % [o.from, o.to - 1, o.ticks, mode, ", player two not topped up" if hurt else ""])
	var names: Array = ["player one (net_seat 0)", "player two (net_seat 1)", "local split play (net_seat -1)"]
	for i in range(3):
		var r: Dictionary = R[i]
		var m: float = maxf(r.min, 1e-6)
		var parts: PackedStringArray = []
		var tot: int = 0
		for k in ["stakes", "awesome", "show-off"]:
			parts.append("%s %.2f" % [k, float(r.n.get(k, 0)) / m])
			tot += int(r.n.get(k, 0))
		print("%s: %.1f minutes; insets a minute %.2f (%s); seconds of inset a minute %.1f; inside their waits %d; strip over a fighter of their fight %d ticks; opened on a moment in their picture %d; opened while busy %d; partner's knock-outs off screen %d, with no inset %d; taken off at once (the last resort) %d" % [names[i], m, float(tot) / m, ", ".join(parts), r.secs / m, r.gap_bad, r.cover, r.seen_open, r.busy_open, r.ko_off, r.ko_missed, r.cuts])
	quit(0)
