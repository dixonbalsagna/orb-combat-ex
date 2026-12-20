extends SceneTree
## The juggle look, read by numbers (Camera, 2026-12-20; docs/camera/pending/juggle-look). A reading, not a check: it passes nothing.
## A two-seat Pile-On with the juggle on (horde_check's T41 setup and its pad _t41pad: about 60 slams a minute), the seats' health and ki
## kept full; the camera as it ships beside the same camera with juggle_look off, on the same match, Reduce flashing on, 1280 by 720.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/juggle_look_read.gd -- [--from=5 --to=7 --ticks=3600 --planet=N --reduced=0|1 --lead=60 --lean=15]
## Reads, for each camera: juggle landings drawn the tick they land, and slam landings (at the horde_slam cue, the point the slam came down on);
## lying juggled bodies drawn; a body in the air drawn; seats off every picture (each listed as SEATOFF); one view and split ticks; the one view's
## zoom (median, tenth); split openings and the rig's reasons; zoom turns and up-and-down turns (2% each way), the most in any 10 s.
const VW: float = 1280.0
const VH: float = 720.0

func _rig(S: SimState, jl: bool, red: bool) -> SplitRig:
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
	r.flash_reduced = red
	r.juggle_look = jl
	r.reset(S, VW, VH)
	return r

## the seats' pad: horde_check's _t41pad (sim/director/tools/horde_check.gd): the nearest pack body, broken ones first, closed on, X, Y, B, X, stick down in turn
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


func _shown(fr: SplitFrame, x: float, y: float, z: float, up: float) -> bool:
	for p in range(2):
		if fr.shows(p) and DrawnPlace.shown(fr, p, DrawnPlace.at(fr, p, x, y, z, up)):
			return true
	return false

func _initialize() -> void:
	var o := {"from": 1, "to": 7, "ticks": 2400, "planet": -1, "reduced": 1, "lead": -1, "lean": -1}
	for a in OS.get_cmdline_user_args():
		for k in o:
			if a.begins_with("--%s=" % k):
				o[k] = int(a.split("=")[1])
	var names: Array = ["juggle look on", "juggle look off"]
	var R: Array = []
	for i in range(2):
		R.append({"land": 0, "land_on": 0, "slam": 0, "slam_on": 0, "lie": 0, "lie_on": 0, "ticks": 0, "seat_off": 0, "z": [], "one": 0, "split": 0, "jug_ticks": 0, "jug_on": 0, "opens": 0, "was": false, "why": {}, "pt_plain": 0, "pt_slam": 0, "slam_fx": 0, "yt": [], "ymax10": 0, "yext": 0.0, "ydir": 0, "zt": [], "zmax10": 0, "zsec": 0.0, "zl": [], "ext": 0.0, "dirn": 0, "w10": 0})
	for sd in range(o.from, o.to):
		# horde_check's T41 setup (Encounter, 2026-12-20): about 60 slams a minute on its pad
		var su: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3, "power": true, "dash": true, "slip": true, "kick": true, "flatOut": 3500.0, "v2": [true, true], "juggle": true}
		if o.planet >= 0:
			su["planet"] = o.planet
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, su)
		var mem: Dictionary = {}
		if not S.hordeOn or not S.jugOn:
			print("juggle_read FAILED: seed %d horde %s juggle %s" % [sd, str(S.hordeOn), str(S.jugOn)])
			quit(1)
			return
		var rigs: Array = [_rig(S, true, o.reduced == 1), _rig(S, false, o.reduced == 1)]
		if o.lean >= 0:
			rigs[0].jug_lean_v = float(o.lean) / 100.0
		for r0 in R:
			r0.zt = []
			r0.zl = []
			r0.dirn = 0
			r0.yt = []
			r0.ydir = 0
			r0.ext = 0.0
		if o.lead >= 0:
			rigs[0].jug_lead = float(o.lead) / 100.0
		var lt: Dictionary = {}
		var slam_at: Dictionary = {}
		for t in range(o.ticks):
			for q in range(2):
				S.fighters[q].hp = S.fighters[q].maxhp
				S.fighters[q].ki = 100.0
			SimCore.step(S, [_pad(S, 0, t, mem), _pad(S, 1, t, mem), null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			for k2 in range(2, S.fighters.size()):
				var f2 = S.fighters[k2]
				if f2.jug != null and int(f2.jug.phase) == SimJuggle.SLAM and f2.state == "juggled":
					slam_at[k2] = Vector3(f2.x, SimJuggle._surface(S, f2.x, f2.y, float(f2.z)), float(f2.z))
			for i in range(2):
				rigs[i].step(S, VW, VH, ev.duplicate())
				var fr: SplitFrame = rigs[i].current()
				var r: Dictionary = R[i]
				r.ticks += 1
				var hp: bool = false
				var hs: bool = false
				for q in rigs[i]._poc_jug:
					if bool(q.slam):
						hs = true
					else:
						hp = true
				r.pt_plain += 1 if hp else 0
				r.pt_slam += 1 if hs else 0
				for e in ev:
					if String(e.type) == "cue" and String(e.kind) == "juggle_slam":
						r.slam_fx += 1
					if String(e.type) == "cue" and String(e.kind) == "horde_slam" and slam_at.has(int(e.actor)):
						var sp: Vector3 = slam_at[int(e.actor)]
						r.slam += 1
						r.slam_on += 1 if _shown(fr, sp.x, sp.y, sp.z, 0.0) else 0
				var sp2: bool = fr.shows(0) and fr.shows(1)
				if sp2 and not r.was:
					r.opens += 1
				r.was = sp2
				if sp2:
					r.split += 1
				else:
					r.one += 1
					r.z.append(float(fr.cam_z[0] if fr.shows(0) else fr.cam_z[1]))
					var lz: float = log(float(fr.cam_z[0] if fr.shows(0) else fr.cam_z[1]))
					var yy: float = float(fr.cam_y[0] if fr.shows(0) else fr.cam_y[1]) * exp(lz) / VH   # (heights of the picture)
					if r.ydir == 0:
						r.yext = yy
						r.ydir = 2
					elif r.ydir == 2:
						if absf(yy - r.yext) > 0.02:
							r.ydir = 1 if yy > r.yext else -1
							r.yext = yy
					elif (yy - r.yext) * r.ydir > 0.0:
						r.yext = yy
					elif absf(yy - r.yext) > 0.02:
						r.ydir = -r.ydir
						r.yext = yy
						r.yt.append(S.tick)
						var m10: int = 0
						for q in r.yt:
							m10 += 1 if S.tick - int(q) <= 600 else 0
						r.ymax10 = maxi(r.ymax10, m10)
					r.zl.append(lz)
					if r.zl.size() > 60:
						r.zsec = maxf(r.zsec, absf(lz - float(r.zl[r.zl.size() - 61])))
					if r.dirn == 0:
						r.ext = lz
						r.dirn = 2
					elif r.dirn == 2:
						if absf(lz - r.ext) > 0.02:
							r.dirn = 1 if lz > r.ext else -1
							r.ext = lz
					elif (lz - r.ext) * r.dirn > 0.0:
						r.ext = lz
					elif absf(lz - r.ext) > 0.02:
						r.dirn = -r.dirn
						r.ext = lz
						r.zt.append(S.tick)
						var n10: int = 0
						for q in r.zt:
							n10 += 1 if S.tick - int(q) <= 600 else 0
						r.zmax10 = maxi(r.zmax10, n10)
				for s in range(2):
					var P = S.fighters[s]
					if not P.out and not _shown(fr, P.x, P.y, float(P.z), CamParams.CHEST):
						r.seat_off += 1
						var pd: Vector2 = DrawnPlace.at(fr, 0, P.x, P.y, float(P.z), CamParams.CHEST)
						print("SEATOFF cam %d seed %d tick %d seat %d sep %.3f shows %s %s drawn %s jugopen %s y %.0f" % [i, sd, S.tick, s, fr.sep, str(fr.shows(0)), str(fr.shows(1)), str(pd), str(rigs[i]._jug_open()), P.y])
				for k in range(2, S.fighters.size()):
					var f = S.fighters[k]
					if f.out or f.jug == null:
						continue
					var j = f.jug
					var on: bool = _shown(fr, f.x, f.y, float(f.z), 0.0)
					if f.state == "juggled" and int(j.phase) == SimJuggle.AIR:
						r.jug_ticks += 1
						r.jug_on += 1 if _shown(fr, f.x, f.y, float(f.z), CamParams.CHEST) else 0
					if f.state == "juggled" and (int(j.phase) == SimJuggle.GROUND or int(j.phase) == SimJuggle.SLAMMED):
						r.lie += 1
						r.lie_on += 1 if on else 0
					if int(j.landT) == S.tick and i == 0:
						lt[k] = true
					if int(j.landT) == S.tick:
						var sl: bool = int(j.phase) == SimJuggle.SLAMMED
						r.land += 1
						r.land_on += 1 if on else 0
			if S.horde.over != 0:
				break
		for i in range(2):
			for w in rigs[i]._mode_reasons:
				R[i].why[w] = int(R[i].why.get(w, 0)) + 1
	var opens: Array = [0, 0]
	print("juggle read: two seats (pad), juggle on, seeds %d to %d, %d ticks each, planet %d, reduced %d" % [o.from, o.to - 1, o.ticks, o.planet, o.reduced])
	for i in range(2):
		var r: Dictionary = R[i]
		var z: Array = r.z
		z.sort()
		print("%s: landings drawn the tick they land %d of %d (slams %d of %d); lying juggled bodies drawn %.1f%% of %d body-ticks; a body in the air drawn %.1f%% of %d; seats off a picture %d ticks of %d; one view %d ticks, split %d; one view's zoom median %.3f, tenth %.3f; opens %d %s; zoom turns (2%% each way) most in any 10 s %d, most change in a second %.0f%%; up-down turns most in 10 s %d (%d in all); ticks with a plain point %d, a slam point %d; juggle_slam events %d" % [names[i], r.land_on, r.land, r.slam_on, r.slam, 100.0 * r.lie_on / maxf(1.0, r.lie), r.lie, 100.0 * r.jug_on / maxf(1.0, r.jug_ticks), r.jug_ticks, r.seat_off, r.ticks, r.one, r.split, z[z.size() / 2] if not z.is_empty() else 0.0, z[z.size() / 10] if not z.is_empty() else 0.0, r.opens, str(r.why), r.zmax10, 100.0 * (exp(r.zsec) - 1.0), r.ymax10, r.yt.size(), r.pt_plain, r.pt_slam, r.slam_fx])
	quit(0)
