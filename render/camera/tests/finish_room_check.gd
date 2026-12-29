extends SceneTree
## finish-room (docs/camera/pending/finish-room): an enemy finished upward is seen rising. For a player on their own screen with whole-body on, the picture
## makes room above at the blow and gives it back.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/finish_room_check.gd -- [--old]
## --reopen lets a new blow open the room while it is still open: the row "the room opens" must fail.
## --old asks the same with the switch off: the two rows "the room opens" and "longer than without the room" must fail. The aimed finisher is on here whatever the data say; it needs the juggle and the
## camera of Orb's state. Places are where the shaders draw a body (DrawnPlace).
const PC = preload("res://render/camera/tests/pile_calm_check.gd")
const VW := 1280.0
const VH := 720.0
const BH := 75.0
const HABITS: Array = ["rest", "toward", "aims"]
const HALF := 30          # ticks: half a second
const SHORT_MOST := 40.0  # the most launches seen rising for less than that, in a hundred (28 with the room, 66 without; the hard ones go fast)
const LOW_MOST := 15.0    # near the ground, the most of the time in the bottom third (whole_body_check's line; 6.6 on 2026-12-25: watch it climb) ...
const ROOM_LOW := 1.0     # ... and how much of it the room itself may add
const LEFT := 0.001        # the room counts as open while this share of it is left: on the tick it may open again a twenty thousandth still is, and nobody sees that
const OPENS := 100        # it opens at least this often over the six fights (176 on 2026-12-28; 0 with the switch off)
const LONGER := 1.02      # the enemies sent up are seen rising this many times as long, all of them together, as in the same flights without the room
const JOLT := 0.094       # the most the picture's pace may change in a tick, widths (the EP's line for a throw)
const SAME := 0.01        # px: rounding, no more
const TILT_PX := 0.5      # px: how far the horizon's tilt, which still settles after the room has shut, may stand the player's chest from where it would be
var failed := 0
var rows := 0


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _rig(S: SimState, on: bool) -> SplitRig:
	var r := SplitRig.new()
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.pile_calm = true
	r.whole_body = true
	r.finish_room = on
	r.calm_brawl = false   # (its own check has the two together: calm_brawl_check.gd)
	r.launch_room = false   # (it takes this room's place and opens on its own: only the rig with finish-room has it, so the two pictures would differ while this one is shut; calm_brawl_check has it on)
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r


var reopen := false


func _init() -> void:
	var on: bool = not OS.get_cmdline_user_args().has("--old")
	reopen = OS.get_cmdline_user_args().has("--reopen")
	DirInterrupt.data().target.enabled = true
	DirFinish.force = 1
	var n := {"rise": [], "near": 0, "low": 0, "low0": 0, "ticks": 0, "cut": 0, "jolt": 0.0, "opens": 0, "early": 0, "open": 0, "most": 0, "shut": 0, "moved": 0, "off": 0.0, "drawn": 0.0, "seen": 0, "seen0": 0}
	for sd in [1017191, 2210477, 4400003, 5550123, 6600007, 8800011]:
		_one(sd, on, n)
	n.rise.sort()
	var m: int = n.rise.size()
	var few := 0
	for x in n.rise:
		few += int(x < HALF)
	var typ: int = n.rise[m / 2] if m > 0 else 0
	ok(m >= 100 and typ >= HALF, "an enemy finished upward is seen rising for %d ticks, typically (at least %d; %d launches)" % [typ, HALF, m])
	ok(m >= 100 and 100.0 * few / m <= SHORT_MOST, "... and for less than %d ticks in %.0f launches of a hundred (at most %.0f)" % [HALF, 100.0 * few / maxf(m, 1), SHORT_MOST])
	ok(n.seen0 >= 1000 and float(n.seen) >= LONGER * float(n.seen0), "... and together for %d ticks, against %d in the same flights without the room: %.3f times as long (at least %.2f)" % [n.seen, n.seen0, float(n.seen) / maxf(n.seen0, 1), LONGER])
	ok(n.near >= 1500 and 100.0 * n.low / n.near <= LOW_MOST and 100.0 * (n.low - n.low0) / n.near <= ROOM_LOW, "near the ground the player is in the bottom third on %.1f%% of %d ticks (at most %.0f), of which the room adds %.1f (at most %.0f)" % [100.0 * n.low / maxf(n.near, 1), n.near, LOW_MOST, 100.0 * (n.low - n.low0) / maxf(n.near, 1), ROOM_LOW])
	ok(n.ticks > 0 and n.cut == 0, "the player's head and feet are in the picture on every one of %d ticks (cut on %d)" % [n.ticks, n.cut])
	ok(n.jolt <= JOLT, "the picture's pace changes by %.4f widths a tick at most (line %.3f)" % [n.jolt, JOLT])
	var whole: int = int(ceil((CamParams.FR_HOLD + CamParams.FR_OUT) * 60.0)) + 2
	ok(n.opens >= OPENS and n.most <= whole and n.early == 0, "the room opens %d times (at least %d), is shut again within %d ticks (at most %d), and never opens again while a thousandth of it is left (%d)" % [n.opens, OPENS, n.most, whole, n.early])
	ok(n.drawn <= TILT_PX, "... and drawn, with the tilt and the wider view on it, the player stands at most %.3f px from where they would (at most %.1f)" % [n.drawn, TILT_PX])
	ok(n.shut > 0 and n.moved == 0, "while it is shut the picture is the one without it, to a hundredth of a pixel (%d ticks, %d not; at most %.5f px off)" % [n.shut, n.moved, n.off])
	_two(on)
	_without(on)
	print("finish_room_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func _setup(sd: int, two: bool) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": not two}, WorldDefault.apply({"horde": true, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []]}, sd, true))
	S.out.fx.clear()
	return S


## Two players in one match: the switch changes nothing.
func _two(on: bool) -> void:
	var S: SimState = _setup(3, true)
	var a: SplitRig = _rig(S, on)
	var b: SplitRig = _rig(S, false)
	var pads: Array = []
	for s in range(2):
		var p = PC.Pad.new()
		p.seat = s
		p.seed = 93 + s
		pads.append(p)
	var st: Dictionary = {}
	var other := 0
	for t in range(1500):
		SimCore.step(S, PC._roam(S, pads, st, t, 3))
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		a.step(S, VW, VH, ev)
		b.step(S, VW, VH, ev)
		other += int(a.current().cam_x != b.current().cam_x or a.current().cam_y != b.current().cam_y or a.current().cam_z != b.current().cam_z)
	ok(other == 0, "two players: the same picture as without it, tick for tick (1500 ticks, %d not)" % other)
	SimCore.dispose(S)


## Without the aimed finisher the switch does nothing: same player, same presses, the finisher off.
func _without(on: bool) -> void:
	DirFinish.force = 0
	var S: SimState = _setup(1017191, false)
	var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	var a: SplitRig = _rig(S, on)
	var b: SplitRig = _rig(S, false)
	var other := 0
	var broken := 0
	var ticks := 0
	for t in range(3600):
		if S.horde.over != 0:
			break
		var inp: SimIntent = _pad(S, 0, pad, t)
		S.fighters[0].hp = S.fighters[0].maxhp
		S.fighters[0].ki = maxf(S.fighters[0].ki, 60.0)
		SimCore.step(S, [inp, null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		a.step(S, VW, VH, ev)
		b.step(S, VW, VH, ev)
		ticks += 1
		for k in range(SimHorde.seats, S.fighters.size()):
			broken += int(S.fighters[k].hd != null and not S.fighters[k].out and S.fighters[k].y > S.fighters[0].y + 2.0 * BH)
		other += int(a._fr_t > -100.0 or a.current().cam_x != b.current().cam_x or a.current().cam_y != b.current().cam_y or a.current().cam_z != b.current().cam_z)
	ok(ticks > 1000 and broken > 0 and other == 0, "without the finisher: the same picture as without it, tick for tick (%d ticks, enemies high over the player on %d, %d not)" % [ticks, broken, other])
	DirFinish.force = 1
	SimCore.dispose(S)


## One rig's camera before the wider view, [x, y, zoom].
func _own_cam(r: SplitRig, f: SplitFrame) -> Array:
	return [f.cam_x[0], f.cam_y[0], f.cam_z[0]] if r._pw_cam.is_empty() else r._pw_cam[0]


func _one(sd: int, on: bool, n: Dictionary) -> void:
	var S: SimState = _setup(sd, false)
	var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	var r: SplitRig = _rig(S, on)
	var plain: SplitRig = _rig(S, false)
	var fly: Dictionary = {}    # body: ticks seen rising so far
	var gone: Dictionary = {}   # ... judged already, until it is no longer sent
	var last = null
	var pan := Vector2.ZERO
	var run := 0
	for t in range(5400):
		if S.horde.over != 0:
			break
		var P = S.fighters[0]
		var inp: SimIntent = _pad(S, 0, pad, t)
		P.hp = P.maxhp
		P.ki = maxf(P.ki, 60.0)
		SimCore.step(S, [inp, null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		var opened: float = r._fr_t
		var was: float = r._fr
		var since: float = r.time - r._fr_t
		var body: int = r._fr_k
		if reopen:   # (the wait taken away on the tick of a new blow)
			for k in range(SimHorde.seats, S.fighters.size()):
				var g = S.fighters[k]
				if g.hd != null and not g.out and DirFinish.sent(g) and DirHorde._tg(g, DirFinish.F_AT) > r._fr_at and (k != r._fr_k or DirHorde._tg(g, DirFinish.F_AT) - r._fr_at > CamParams.FR_SAME) and DirHorde._tg(g, DirFinish.F_BY) % 8 == 1 and (DirHorde._tg(g, DirFinish.F_BY) / 8) in [DirFinish.UP, DirFinish.UP_AWAY]:
					r._fr_t = minf(r._fr_t, r.time - 60.0)
					opened = r._fr_t
		r.step(S, VW, VH, ev)
		plain.step(S, VW, VH, ev)
		var fr: SplitFrame = r.current()
		if r._fr_t != opened:
			n.opens += 1
			n.early += int(was > LEFT)
			if was > 0.0:
				print("  opened again: seed %d, tick %d, %.0f ticks after the last time, for body %d (the last was for body %d); %.6f of the room was left" % [sd, t, since * 60.0 + 1.0, r._fr_k, body, was])
		run = run + 1 if r._fr > 0.0 else 0
		n.most = maxi(n.most, run)
		if r._fr == 0.0 and r.time - r._fr_t > 0.1:
			n.shut += 1
			var q: SplitFrame = plain.current()
			# (the camera's own picture, before pile-wider draws it further out: that step's 43 px floor reads how tall the player is drawn, so the height tilt,
			# which follows the camera's height and settles for a while after the room has shut, moved the drawn size by up to a pixel on 37 of 16,057 ticks)
			var a: Array = _own_cam(r, fr)
			var b: Array = _own_cam(plain, q)
			var off: float = maxf(maxf(absf(SimWrap.sdx(b[0], a[0])), absf(a[1] - b[1])) * b[2], absf(a[2] / b[2] - 1.0) * VW * 0.5)
			n.drawn = maxf(n.drawn, (DrawnPlace.at(fr, 0, P.x, P.y, P.z, CamParams.CHEST) - DrawnPlace.at(q, 0, P.x, P.y, P.z, CamParams.CHEST)).length())
			n.off = maxf(n.off, off)
			n.moved += int(off > SAME)
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			var way: int = 0 if f.hd == null or f.out or not DirFinish.sent(f) else DirHorde._tg(f, DirFinish.F_BY)
			if way % 8 != 1 or not (way / 8) in [DirFinish.UP, DirFinish.UP_AWAY]:
				if fly.has(k):
					n.rise.append(maxi(int(fly[k]), HALF))   # (it ended while still seen: all of its rise was)
				fly.erase(k)
				gone.erase(k)
				continue
			if not DirFinish.held(f) and f.vy > 0.0:   # (the same body on the same tick, in both pictures)
				for two in [[fr, "seen"], [plain.current(), "seen0"]]:
					var spot: Vector2 = DrawnPlace.at(two[0], 0, f.x, f.y, f.z, CamParams.CHEST)
					n[two[1]] += int(spot.x >= 0.0 and spot.x <= VW and spot.y >= 0.0 and spot.y <= VH)
			if DirFinish.held(f) or gone.has(k) or (f.vy <= 0.0 and not fly.has(k)):
				continue
			var at: Vector2 = DrawnPlace.at(fr, 0, f.x, f.y, f.z, CamParams.CHEST)
			var seen: bool = at.x >= 0.0 and at.x <= VW and at.y >= 0.0 and at.y <= VH
			if seen and f.vy > 0.0:
				fly[k] = int(fly.get(k, 0)) + 1
			else:
				n.rise.append(maxi(int(fly.get(k, 0)), HALF) if seen else int(fly.get(k, 0)))
				fly.erase(k)
				gone[k] = true
		if P.out or r.sep > 0.0 or r.solo_kind != "" or r.intro_active:
			last = null
			continue
		var feet: Vector2 = DrawnPlace.at(fr, 0, P.x, P.y, P.z, 0.0)
		var head: Vector2 = DrawnPlace.at(fr, 0, P.x, P.y, P.z, CamParams.BODY_H)
		n.ticks += 1
		n.cut += int(feet.y > VH or head.y < 0.0)
		if P.y - WorldTerrain.groundY(S, P.x, P.z) < 2.0 * CamParams.BODY_H:
			n.near += 1
			n.low += int((feet.y + head.y) * 0.5 > VH * 2.0 / 3.0)
			var pf: SplitFrame = plain.current()
			n.low0 += int((DrawnPlace.at(pf, 0, P.x, P.y, P.z, 0.0).y + DrawnPlace.at(pf, 0, P.x, P.y, P.z, CamParams.BODY_H).y) * 0.5 > VH * 2.0 / 3.0)
		var now := Vector3(fr.cam_x[0], fr.cam_y[0], fr.cam_z[0])
		if last != null and not fr.cut:
			var v := Vector2(SimWrap.sdx(last.x, now.x), now.y - last.y) * now.z / VW
			n.jolt = maxf(n.jolt, (v - pan).length())
			pan = v
		last = now
	SimCore.dispose(S)


## A scripted player who breaks the pack, juggles and ends every juggle with a finish straight up.
func _pad(S: SimState, s: int, p: Dictionary, t: int) -> SimIntent:
	var i := SimIntent.new()
	var A = S.fighters[s]
	if A.out or A.hd.phase == 7:
		return i
	var k: int = S.horde.mark[s]
	var M = S.fighters[k]
	if M.out or M.hd.kind == 0:
		return i
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var d: float = SimDetMath.hypot(dx, dy)
	if p.hold > 0:   # a held B
		p.hold -= 1
		i.sigHeld = p.hold > 0
		if p.said == "toward":
			p.stick.x = 1.0 if dx >= 0.0 else -1.0   # it stays toward the enemy, whichever side they're on by now
		i.mx = p.stick.x
		i.my = p.stick.y
		return i
	if d > 2.0 * BH:
		i.mx = clampf(dx / maxf(d, 1.0), -1.0, 1.0)
		i.my = clampf(dy / maxf(d, 1.0), -1.0, 1.0)
	if A.hd.at != 0 or t % 7 != s:
		return i
	if not DirHorde.broken(M):
		p.n = 0
		if d < 4.0 * BH:
			i.light = (t / 7) % 3 != 0
			i.heavy = not i.light
		return i
	if p.last != k * 100000 + S.horde.felled:
		p.last = k * 100000 + S.horde.felled
		p.n = 0
		var q: float = SimRng.keyed(int(S.game.seed), "pad", t * 2 + s)
		p.want = 1 + int(q * 3.0)
		p.habit = HABITS[int(q * 977.0) % 3]
	if not DirHorde.jugOk(M) or d > 4.0 * BH:
		return i
	if p.n < p.want and not DirHorde._onGround(M):
		p.n += 1
		i.light = true
		return i
	var fw: float = 1.0 if dx >= 0.0 else -1.0
	p.stick = Vector2(0.0, 1.0)
	p.said = p.habit   # (the habit at the press: the partner's kill can change the next one while this blow still flies)
	i.sig = true
	i.sigHeld = true
	p.hold = [2, 2, 14, 32][(t / 35) % 4]
	i.mx = p.stick.x
	i.my = p.stick.y
	return i
