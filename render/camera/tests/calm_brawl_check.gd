extends SceneTree
## calm-brawl (docs/camera/pending/calm-brawl): under Reduce flashing one player's Pile-On picture moves less in an ordinary brawl, an enemy sent up is seen
## as long as before, the player is never cut, and nobody else's picture changes. The same fights with it and without it, side by side.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/calm_brawl_check.gd -- [--old]
## --old asks the same with the switch off: the first two rows must fail. The aimed finisher is on here whatever the data say; it needs the juggle and the
## camera of Orb's state. Places are where the shaders draw a body (DrawnPlace).
const PC = preload("res://render/camera/tests/pile_calm_check.gd")
const VW := 1280.0
const VH := 720.0
const BH := 75.0
const HABITS: Array = ["rest", "toward", "aims"]
const HALF := 30        # ticks: half a second
const JOLT := 0.094     # the most the picture's pace may change in a tick, widths (the EP's line for a throw)
const AHEAD := 0.02     # going one way: at most this much less of the width ahead than without it
const WAY_MOST := 0.92    # the way the picture goes, at most this share of the way without it
const ACROSS_MORE := 3.0 # ... and it stands still ACROSS this much more of the time, of a hundred: the wider still box is across, and the room above a launch (which goes out with calm on and off alike) never moves the picture across
const SEEN_LESS := 2     # an enemy sent up is typically seen at most this many ticks less than without it ...
const SHORT_NET := 10    # ... and, the same launches in pairs, at most this many more of them seen for less than half a second only with it than only without it.
                         # (The EP, 29 December 2026, AFTER seeing the figures: 16 only with it, 11 only without, of 219. Until then: at most 2 more in a hundred, and it was 22.4 against 20.1. The picture stands still more in return.)
const LAUNCHES := 150    # ... of at least this many launches
const LOW_MOST := 15.0   # near the ground, the most of the time in the bottom third, of a hundred (whole_body_check's line)
const LOW_MORE := 1.0    # ... and at most this much more of it than without it
var pairs := [0, 0]      # launches seen for less than HALF only with calm-brawl, and only without it
var tell_pairs: bool = OS.get_cmdline_user_args().has("--pairs")   # names each of them
var failed := 0
var rows := 0


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _rig(S: SimState, on: bool, reduced: bool = true, room: bool = true) -> SplitRig:
	var r := SplitRig.new()
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = reduced
	r.pile_calm = true
	r.whole_body = true
	r.finish_room = room
	r.calm_brawl = on
	r.pile_wider = 0.0   # (off: this check compares today's rules at the camera's own size. The share has its own rows, how long an enemy sent up is seen, in pile_wider_check.)
	r.test_human_slot = -2
	r.reset(S, VW, VH)
	return r


func _init() -> void:
	var on: bool = not OS.get_cmdline_user_args().has("--old")
	DirInterrupt.data().target.enabled = true
	DirFinish.force = 1
	var n := {"way": [[], []], "still": [0, 0], "across": [0, 0], "steps": [0, 0], "open": [0, 0, 0], "shut": [0, 0], "shut_still": [0, 0], "ticks": [0, 0], "cut": [0, 0], "near": [0, 0], "low": [0, 0], "jolt": [0.0, 0.0], "seen": [[], []]}
	for sd in [1017191, 2210477, 4400003, 5550123, 6600007, 8800011]:
		var was := [n.across[0], n.across[1], n.steps[0], n.steps[1]]
		_fight(sd, on, n)
		print("FIGHT %d: still across %.1f / %.1f %% of %d ticks (with / without)" % [sd, 100.0 * (n.across[0] - was[0]) / maxf(n.steps[0] - was[2], 1.0), 100.0 * (n.across[1] - was[1]) / maxf(n.steps[1] - was[3], 1.0), n.steps[0] - was[2]])
	var mean := [0.0, 0.0]
	var busy := [0.0, 0.0]
	var still := [0.0, 0.0]
	var typ := [0, 0]
	var few := [0.0, 0.0]
	for i in range(2):
		for x in n.way[i]:
			mean[i] += float(x) / maxf(n.way[i].size(), 1.0)
		n.way[i].sort()
		n.seen[i].sort()
		busy[i] = float(n.way[i][int(n.way[i].size() * 0.9)])
		still[i] = 100.0 * n.still[i] / maxf(n.ticks[i], 1.0)
		typ[i] = int(n.seen[i][n.seen[i].size() / 2])
		for x in n.seen[i]:
			few[i] += 100.0 * int(x < HALF) / n.seen[i].size()
	print("FIGURES seconds %d, way a second %.3f / %.3f widths, busy second %.3f / %.3f, still %.1f / %.1f %%, launches %d seen %d / %d ticks, short %.1f / %.1f %%, cut %d / %d, jolt %.4f / %.4f (with / without)" % [n.way[0].size(), mean[0], mean[1], busy[0], busy[1], still[0], still[1], n.seen[0].size(), typ[0], typ[1], few[0], few[1], n.cut[0], n.cut[1], n.jolt[0], n.jolt[1]])
	ok(n.way[0].size() > 200 and mean[0] <= WAY_MOST * mean[1], "the picture moves %.2f widths a second, against %.2f without it (at most %.0f%% of it; %d seconds)" % [mean[0], mean[1], WAY_MOST * 100.0, n.way[0].size()])
	print("FIGURES the room above a launch is open by over 0.2%% / 2%% / 10%% for %.1f / %.1f / %.1f %% of the time" % [100.0 * n.open[0] / maxf(n.ticks[0], 1.0), 100.0 * n.open[1] / maxf(n.ticks[0], 1.0), 100.0 * n.open[2] / maxf(n.ticks[0], 1.0)])
	print("FIGURES with the room above a launch shut in both: %d ticks, still %.1f / %.1f %%" % [n.shut[0], 100.0 * n.shut_still[0] / maxf(n.shut[0], 1.0), 100.0 * n.shut_still[1] / maxf(n.shut[1], 1.0)])
	var across := [100.0 * n.across[0] / maxf(n.steps[0], 1.0), 100.0 * n.across[1] / maxf(n.steps[1], 1.0)]
	ok(n.steps[0] > 10000 and across[0] >= across[1] + ACROSS_MORE, "... and it stands still across %.1f%% of the time, against %.1f%% (at least %.1f more; %d ticks; still every way, zoom too, %.1f%% against %.1f%%)" % [across[0], across[1], ACROSS_MORE, n.steps[0], still[0], still[1]])
	ok(n.seen[0].size() >= LAUNCHES and typ[0] >= typ[1] - SEEN_LESS and pairs[0] - pairs[1] <= SHORT_NET, "an enemy sent up is seen %d ticks, typically, against %d (at most %d less), and for less than %d on %d launches only with it, on %d only without it (at most %d more; %d launches, at least %d)" % [typ[0], typ[1], SEEN_LESS, HALF, pairs[0], pairs[1], SHORT_NET, n.seen[0].size(), LAUNCHES])
	ok(n.ticks[0] > 0 and n.cut[0] == 0, "the player's head and feet are in the picture on every one of %d ticks (cut on %d)" % [n.ticks[0], n.cut[0]])
	var low := [100.0 * n.low[0] / maxf(n.near[0], 1.0), 100.0 * n.low[1] / maxf(n.near[1], 1.0)]
	ok(n.near[0] > 1500 and low[0] <= LOW_MOST and low[0] <= low[1] + LOW_MORE, "near the ground the player is in the bottom third on %.1f%% of %d ticks, against %.1f%% without it (at most %.0f, and %.0f more)" % [low[0], n.near[0], low[1], LOW_MOST, LOW_MORE])
	ok(n.jolt[0] <= JOLT, "the picture's pace changes by %.4f widths a tick at most (line %.3f)" % [n.jolt[0], JOLT])
	_ahead(on)
	_same(1, on, false, true, "Reduce flashing off")
	_same(1, on, true, false, "without the room above a launch")
	_same(2, on, true, true, "two players")
	print("calm_brawl_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


func _setup(sd: int, two: bool) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": not two}, WorldDefault.apply({"horde": true, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []]}, sd, true))
	S.out.fx.clear()
	return S


## Where the switch has no say, it changes nothing: the same picture tick for tick.
func _same(players: int, on: bool, reduced: bool, room: bool, what: String) -> void:
	var S: SimState = _setup(3, players == 2)
	var a: SplitRig = _rig(S, on, reduced, room)
	var b: SplitRig = _rig(S, false, reduced, room)
	var pads: Array = []
	var one: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	for s in range(players):
		var p = PC.Pad.new()
		p.seat = s
		p.seed = 93 + s
		pads.append(p)
	var st: Dictionary = {}
	var other := 0
	for t in range(1500):
		SimCore.step(S, PC._roam(S, pads, st, t, 3) if players == 2 else [_pad(S, 0, one, t), null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		a.step(S, VW, VH, ev)
		b.step(S, VW, VH, ev)
		other += int(a.current().cam_x != b.current().cam_x or a.current().cam_y != b.current().cam_y or a.current().cam_z != b.current().cam_z)
	ok(other == 0, "%s: the same picture as without it, tick for tick (1500 ticks, %d not)" % [what, other])
	SimCore.dispose(S)


## A player who keeps going one way sees as far ahead as without it, from two and a half seconds on, both ways round.
func _ahead(on: bool) -> void:
	for way in [1.0, -1.0]:
		var S: SimState = _setup(1017191, false)
		var rs: Array = [_rig(S, on), _rig(S, false)]
		var least := [1.0, 1.0]
		var gone := 0
		for t in range(300):
			var i := SimIntent.new()
			i.mx = way if t >= 60 else 0.0
			S.fighters[0].hp = S.fighters[0].maxhp
			SimCore.step(S, [i, null, null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			for k in range(2):
				rs[k].step(S, VW, VH, ev)
				var P = S.fighters[0]
				var q: Vector2 = DrawnPlace.at(rs[k].current(), 0, P.x, P.y, P.z, CamParams.CHEST)
				if t >= 210:
					least[k] = minf(least[k], 1.0 - q.x / VW if way > 0.0 else q.x / VW)
			gone += int(absf(S.fighters[0].vx) >= CamParams.CB_GO_V)
		ok(gone > 150 and least[0] >= least[1] - AHEAD, "going %s for four seconds: %.2f of the width is ahead of the player at the least, against %.2f (moving on %d ticks)" % ["right" if way > 0.0 else "left", least[0], least[1], gone])
		SimCore.dispose(S)


func _fight(sd: int, on: bool, n: Dictionary) -> void:
	var S: SimState = _setup(sd, false)
	var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "rest", "said": "rest", "last": 0}
	var rs: Array = [_rig(S, on), _rig(S, false)]
	var last: Array = [null, null]
	var pan: Array = [Vector2.ZERO, Vector2.ZERO]
	var sum := [0.0, 0.0]
	var up: Dictionary = {}   # body: [ticks seen, gone from the picture] for each rig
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
		for i in range(2):
			rs[i].step(S, VW, VH, ev)
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			var by: int = 0 if f.hd == null or f.out or not DirFinish.sent(f) else DirHorde._tg(f, DirFinish.F_BY)
			if by % 8 != 1 or not (by / 8) in [DirFinish.UP, DirFinish.UP_AWAY]:
				if up.has(k):
					for i in range(2):
						n.seen[i].append(up[k][i][0])
					var with_: int = up[k][0][0]
					var bare_: int = up[k][1][0]
					if (with_ < HALF) != (bare_ < HALF):
						pairs[int(bare_ < HALF)] += 1
						if tell_pairs:
							print("  SHORT %d tick %d, body %d: seen %d ticks with, %d without" % [sd, t, k, with_, bare_])
				up.erase(k)
				continue
			if not up.has(k):
				up[k] = [[0, false], [0, false]]
			if DirFinish.held(f):
				continue
			for i in range(2):
				var at: Vector2 = DrawnPlace.at(rs[i].current(), 0, f.x, f.y, f.z, CamParams.CHEST)
				if at.x < 0.0 or at.x > VW or at.y < 0.0 or at.y > VH:
					up[k][i][1] = true
				up[k][i][0] += int(not up[k][i][1])
		for i in range(2):
			var r: SplitRig = rs[i]
			if P.out or r.sep > 0.0 or r.solo_kind != "" or r.intro_active:
				last[i] = null
				continue
			var fr: SplitFrame = r.current()
			n.ticks[i] += 1
			n.cut[i] += int(DrawnPlace.at(fr, 0, P.x, P.y, P.z, 0.0).y > VH or DrawnPlace.at(fr, 0, P.x, P.y, P.z, CamParams.BODY_H).y < 0.0)
			if P.y - WorldTerrain.groundY(S, P.x, P.z) < 2.0 * CamParams.BODY_H:
				n.near[i] += 1
				n.low[i] += int((DrawnPlace.at(fr, 0, P.x, P.y, P.z, 0.0).y + DrawnPlace.at(fr, 0, P.x, P.y, P.z, CamParams.BODY_H).y) * 0.5 > VH * 2.0 / 3.0)
			var now := Vector3(fr.cam_x[0], fr.cam_y[0], fr.cam_z[0])
			if last[i] != null and not fr.cut:
				var v := Vector2(SimWrap.sdx(last[i].x, now.x), now.y - last[i].y) * now.z / VW
				n.jolt[i] = maxf(n.jolt[i], (v - pan[i]).length())
				pan[i] = v
				sum[i] += v.length()
				var stands: int = int(v.length() < 1.0e-5 and absf(now.z / last[i].z - 1.0) < 1.0e-6)
				n.still[i] += stands
				n.steps[i] += 1
				n.across[i] += int(absf(v.x) < 1.0e-5)
				for q in range(3):
					n.open[q] += int(i == 0 and rs[0]._lr > [0.002, 0.02, 0.1][q])
				if rs[0]._lr < 0.002 and rs[1]._lr < 0.002:   # (launch-room goes out for a launch with calm on and off alike. Under 0.2% wider is shut: its way back never quite ends)
					n.shut[i] += 1
					n.shut_still[i] += stands
			last[i] = now
		if t % 60 == 59:
			for i in range(2):
				n.way[i].append(sum[i])
				sum[i] = 0.0
	SimCore.dispose(S)


## A scripted player who breaks the pack, juggles and ends every juggle with a finish straight up.
static func _pad(S: SimState, s: int, p: Dictionary, t: int) -> SimIntent:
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
