extends SceneTree
## struggle-beam (docs/camera/pending/struggle-beam; pieces.struggleBeam in data/camera/swing.json, off): after a struggle pushed all the way ("overwhelmed" and "burst") no split
## opens until the winner's beam is over, unless a fighter would leave the picture first. Needs Orb's state and docs/combat/pending/struggle-through 1 to 8.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/struggle_beam_check.gd [-- --old]
## --old: the switch stays off, so the split cuts the beam and the first row must fail.
const VW := 1280.0
const VH := 720.0
const BH := 75.0
const JOLT := 0.094   # the most a picture's pace may change in a tick, widths (the EP's line for a throw)
const AFTER := 50     # ticks each case is played on after the ending
# how far apart, how much higher the defender stands, how high over the ground, in body heights; the winner's power level and the loser's
const FORMS: Array = [[11.0, 0.0, 3.0, 1.0, 1.0], [11.0, 0.0, 3.0, 4.0, 1.0], [18.0, 2.0, 6.0, 1.0, 1.0], [18.0, 2.0, 6.0, 4.0, 1.0], [26.0, 0.0, 6.0, 4.0, 1.0],
	[6.0, 0.0, 3.0, 4.0, 1.0], [11.0, 10.0, 5.0, 4.0, 1.0], [11.0, -10.0, 14.0, 4.0, 1.0]]

var rows := 0
var failed := 0
var old := false


func _init() -> void:
	old = OS.get_cmdline_user_args().has("--old")
	if not CamPlaces.piece("throwWide"):
		print("struggle_beam_check: FAILED to start: it needs Orb's state (node tools/orb-state.mjs .)")
		quit(2)
		return
	SimInputData.load_and_apply()
	DirBeam.burstForce = 1
	DirBeamSpace.setForce(1)
	WorldStruggleMeet.block()["enabled"] = true
	var all: Array = []
	for planet in [7, 4]:
		for form in range(FORMS.size()):
			for win in [0, 1]:
				for human in [0, -2]:   # (against the computer, and two people on one PC)
					all.append(_one(planet, form, win, human))
	var n: int = all.size()
	var word: int = all.filter(func(c): return c.word == "overwhelmed burst" and c.beam > 0).size()
	_ok(word == n, "staged: the ending says it goes off and the winner's beam goes on: %d of %d" % [word, n])
	var cut_new: Array = all.filter(func(c): return c.new.split >= 0 and c.new.split <= c.beam and not c.new.gave)
	var cut_old: Array = all.filter(func(c): return c.today.split >= 0 and c.today.split <= c.beam)
	_ok(cut_new.is_empty(), "no split opens while the beam is there, but where a fighter would leave: %d of %d do" % [cut_new.size(), n])
	_ok(cut_old.size() > 0, "(without the switch it does in %d of %d, or the cases ask nothing)" % [cut_old.size(), n])
	var gave: Array = all.filter(func(c): return c.new.gave)
	_ok(gave.size() * 2 <= cut_old.size(), "a fighter would leave first, so the split wins: %d of the %d the beam was cut in (at most half, or the wait isn't worth it)" % [gave.size(), cut_old.size()])
	var lost: Array = all.filter(func(c): return c.new.lost > c.today.lost)
	_ok(lost.is_empty(), "both fighters are whole on every tick until the split has opened, or as often as today: %d of %d are worse; not whole on %d ticks in all, today %d" % [lost.size(), n, _sum(all, "new", "lost"), _sum(all, "today", "lost")])
	var worst: float = 0.0
	var worst_old: float = 0.0
	for c in all:
		worst = maxf(worst, c.new.jolt)
		worst_old = maxf(worst_old, c.today.jolt)
	_ok(worst <= maxf(JOLT, worst_old), "the split opens as smoothly as today: the pace of a picture changes by at most %.4f widths in a tick, today %.4f (at most %.3f, or as today)" % [worst, worst_old, JOLT])
	print("struggle_beam_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func _ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _sum(all: Array, side: String, what: String) -> int:
	return all.reduce(func(s, c): return s + int(c[side][what]), 0)


func _rig(S: SimState, human: int, new_: bool) -> SplitRig:
	var r := SplitRig.new()   # (as main.gd sets it; throw_real_check's)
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
	r.test_human_slot = human
	r.throw_wide = true
	r.struggle_beam = new_
	r.reset(S, VW, VH)
	return r


## One ending: the struggle runs 20 ticks, then its meeting point is put at the loser on the last tick of its last window (struggle_burst_check._end's way). The same match to both cameras.
func _one(planet: int, form: int, win: int, human: int) -> Dictionary:
	var fo: Array = FORMS[form]
	var S := SimCore.createSim()
	SimCore.newMatch(S, 5, {"p1": false, "p2": false}, {"horde": false, "intro": false, "v2": [true, true], "planet": planet, "touch": 3, "planetGen": 3, "planetSize": "big"})
	var A = S.fighters[0]
	var D = S.fighters[1]
	var none := SimIntent.new()
	D.x = SimWrap.wrap(A.x + float(fo[0]) * BH)
	A.y = maxf(WorldTerrain.groundY(S, A.x, A.z), WorldTerrain.groundY(S, D.x, D.z)) + float(fo[2]) * BH
	D.y = A.y + float(fo[1]) * BH
	for f in S.fighters:
		f.ai = null
		f.ki = 100.0
		f.hp = 100000.0
		f.vx = 0.0
		f.vy = 0.0
		f.state = "locked"
	S.fighters[win].tier = float(fo[3])
	S.fighters[1 - win].tier = float(fo[4])
	var ex = DirExchange.newEx(A, D, "sig")
	DirExchange.install(S, ex)
	DirBeam.startClash(S, ex, "", 0.0)
	var rigs: Array = [_rig(S, human, false), _rig(S, human, not old)]
	var got: Array = []
	for k in range(2):
		got.append({"split": -1, "open": -1, "lost": 0, "jolt": 0.0, "gave": false, "was": null, "pace": [Vector3.ZERO, Vector3.ZERO]})
	var end := -1
	var beam := -1
	var word := ""
	var W = S.fighters[win]
	for t in range(20 + 10 + AFTER):
		if t == 20:
			var rb = DirBeam._struggleBeat(ex)
			rb.args.bs.mid = 1.0 if win == 0 else 0.0
			S.game.clash.mid = rb.args.bs.mid
			rb.args.bs.t0 = ex.t - float(int(DirBeam._bs().pulses) * int(DirBeam._bs().pulseTicks) + int(DirBeam._bs().surgeTicks) - 1) / 60.0
		SimCore.step(S, [none, none])
		var fx: Array = S.out.fx.duplicate()
		for e in fx:
			if e.type == "cue" and String(e.kind) == "beam_end" and end < 0:
				end = t
				word = "%s %s" % [String(e.text), String(e.source)]
		if end >= 0 and S.beams.any(func(b): return b.A == W):
			beam = t - end
		for k in range(2):
			rigs[k].step(S, VW, VH, fx)
			if end >= 0:
				_look(S, rigs[k], got[k], t - end)
		S.out.fx.clear()
		S.out.feed.clear()
		if end >= 0 and t - end >= AFTER:
			break
	got[1].gave = rigs[1].sb_gave > 0
	for g in got:
		g.erase("was")
		g.erase("pace")
	print("  planet %d, %.0f bh apart, %.0f higher, power %d on %d, won by %d, %s: %s; the beam is there to tick %d; the split is asked for at %d (today %d)%s; not whole %d (%d); pace %.4f (%.4f)" % [planet, fo[0], fo[1], fo[3], fo[4], win + 1, "two people" if human == -2 else "the computer", word, beam, got[1].split, got[0].split, ", a fighter would leave" if got[1].gave else "", got[1].lost, got[0].lost, got[1].jolt, got[0].jolt])
	SimCore.dispose(S)
	return {"word": word, "beam": beam, "today": got[0], "new": got[1]}


func _look(S: SimState, r: SplitRig, g: Dictionary, t: int) -> void:
	var f: SplitFrame = r.current()
	if g.split < 0 and r.split_wanted:
		g.split = t
	if g.open < 0 and f.sep >= 0.999:
		g.open = t
	if g.open < 0:   # (until the halves have the screen)
		for b in S.fighters.slice(0, 2):
			g.lost += int(not _whole(f, Vector3(b.x, b.y, b.z), b.state in ["launched", "down"]))
	var now: Array = [Vector3(f.cam_x[0], f.cam_y[0], f.cam_z[0]), Vector3(f.cam_x[1], f.cam_y[1], f.cam_z[1])]
	if g.was != null:
		for i in range(2):
			var p := Vector3(SimWrap.sdx(g.was[i].x, now[i].x) * now[i].z / VW, (now[i].y - g.was[i].y) * now[i].z / VW, 0.5 * (now[i].z / g.was[i].z - 1.0))
			if f.shows(i) and t > 1:
				g.jolt = maxf(g.jolt, (p - g.pace[i]).length())
			g.pace[i] = p
	g.was = now


## Feet, chest, head and both ends of a body are drawn in one half, or in the two together while the line between them moves.
func _whole(f: SplitFrame, at: Vector3, flat: bool) -> bool:
	var half: float = 37.0 if flat else 12.0
	var any := [false, false, false, false, false]
	for i in range(2):
		if f.shows(i):
			for h in range(5):
				var p: Array = [[0.0, 2.0], [0.0, CamParams.CHEST], [0.0, 73.0], [-half, CamParams.CHEST], [half, CamParams.CHEST]][h]
				any[h] = any[h] or DrawnPlace.shown(f, i, DrawnPlace.at(f, i, at.x + p[0], at.y, at.z, p[1]))
	return not any.has(false)
