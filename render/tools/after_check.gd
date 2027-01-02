extends SceneTree
## After-images against Legal's m12 (docs/legal/movegen-banned.json: at most five whole-figure ghosts round one fighter
## from all sources), and a bright beam's tail (headless, through the real main scene).
## After-images:
## - real matches with rushes in them (AI against AI from seed 7, whose tick 307 once had six, then the next seed, up to
##   MATCHES matches, until one reaches the five: a data change that moves the fight moves the rush, and the energy model
##   with the dash took seed 7's out): on no tick are more than RenderLook.AFTER_MAX drawn round a fighter, five are
##   reached, and on every tick the number drawn is the number VFX's tally reads for him (render/vfx/ghost_tally.gd,
##   which gives VFX's own ghosts what is left of five);
## - more than five alive round one fighter (two sent in a tick): five are drawn, and the ones left out are the oldest;
## - one still within RenderLook.AFTER_CLEAR of its fighter is not drawn and takes no place of the five.
## A beam's tail (BeamView.tail_at):
## - a short beam's tail is where it always was, bright or calm;
## - a planet-crossing beam's bright tail uncovers no more than RenderLook.BEAM_TAIL_PX pixels a tick, at any zoom,
##   and its calm tail is where it always was.
## Two beams that meet (BeamView.update): each goes on as lit as it was last drawn while the clash's own strength comes up, at one tick a
##   frame and at three; a beam that had already left its fighter's hands comes up from dark, never whole at once.
## The beam that goes on through a struggle's loser (BeamView.runs_out, docs/rendering/pending/beam-runs-out): with it on, whole until its tail leaves the hand and no step of more than half
##   its strength to its end, near and far, and drawn so; every other beam, and this one with it off, to the last digit as before.
##   godot --headless --path . --script res://render/tools/after_check.gd [-- --seed=7 --ticks=900]

const DT: float = 1.0 / 60.0
const MATCHES: int = 20   # the real matches tried, a seed apart, before "no rush" fails (about 4 s each; the energy model's first five was seed 16)

var main: Node
var fails: int = 0
var seed_n: int = 7
var ticks: int = 900


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			seed_n = int(a.substr(7))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	main.strip_ground = true   # the old strip ground: this check's rules are the strip world's (A-RENDER-01's classing run)
	vpn.add_child(main)
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["ok   " if ok else "FAIL ", what])
	if not ok:
		fails += 1


func _views() -> Array:
	var out: Array = [main.pane.particles]
	for p in main.all_panes():
		if not out.has(p.particles):
			out.append(p.particles)
	return out


## The most after-images any pane drew round fighter s on the last frame.
func _drawn(s: int) -> int:
	var m: int = 0
	for pv in _views():
		if pv.after_count.size() > s:
			m = maxi(m, pv.after_count[s])
	return m


func _run() -> void:
	await process_frame
	main.started = true
	var host: SimHost = null
	var S: SimState = null
	var peak: Array = [0, 0]
	var tally_peak: Array = [0, 0]
	var differ: int = 0
	var first: String = ""
	var played: Array = []
	var reached_in: int = -1
	for m in range(MATCHES):
		var sd: int = seed_n + m
		main.start_match(sd, {"p1": true, "p2": true}, {"intro": "skip", "horde": false})   # a duel: a setup that names no "horde" plays a Pile-On in Orb's state
		host = main.host
		S = host.S
		host.vfx.auto_quality = false
		host.vfx.force_reduced = false
		while host.loading():
			main.frame(DT)
		var t_end: int = host.ticks + ticks
		while host.ticks < t_end and S.game.ko == null:
			host.acc = DT * 0.9999
			main.frame(DT)
			for s in range(2):
				var d: int = _drawn(s)
				var t: int = int(host.vfx.ghosts.after_now[s])
				peak[s] = maxi(peak[s], d)
				tally_peak[s] = maxi(tally_peak[s], t)
				if d != mini(t, RenderLook.AFTER_MAX):
					differ += 1
					if first == "":
						first = "seed %d, tick %d, fighter %d: %d drawn, the tally reads %d" % [sd, host.ticks, s, d, t]
		played.append("seed %d, %d ticks" % [sd, host.ticks - t_end + ticks])
		if maxi(peak[0], peak[1]) >= RenderLook.AFTER_MAX:
			reached_in = sd
			break
	var most: int = maxi(peak[0], peak[1])
	_expect(most <= RenderLook.AFTER_MAX and VfxGhostTally.after_ticks() == RenderLook.AFTER_MAX, "%s: at most %d after-images are drawn round a fighter on any tick (%s; the limit is %d), and VFX's tally takes one to be shown %d ticks" % ["; ".join(played), most, str(peak), RenderLook.AFTER_MAX, VfxGhostTally.after_ticks()])
	_expect(most == RenderLook.AFTER_MAX, "a match has a rush in it: the five are reached (%d, %s), so the limit is tried" % [most, ("seed %d" % reached_in) if reached_in >= 0 else "in none of %d matches" % played.size()])
	_expect(differ == 0, "on every tick the number drawn round each fighter is the number VFX's tally reads for him (its peaks %s)%s" % [str(tally_peak), "" if differ == 0 else ": %d differ, first at %s" % [differ, first]])
	# More than five alive round one fighter: eight in his colour, one a third of a tick older than the last, well off him.
	var f = S.fighters[0]
	host.fxv.parts.clear()
	var made: Array = []
	for i in range(8):
		var p := SimFxView.Part.new()
		p.type = "after"; p.life = 0.16; p.col = str(f.aura); p.face = f.face
		p.age = DT * (0.2 + 0.3 * float(i))
		p.x = SimWrap.wrap(f.x - 120.0 - 30.0 * float(i)); p.y = f.y
		host.fxv.parts.append(p)
		made.append(p)
	host.acc = 0.0
	main.frame(0.0)
	var pv: ParticleView = main.pane.particles
	var skipped_old: bool = pv._after_skip.size() == 3
	for i in range(8):
		skipped_old = skipped_old and pv._after_skip.has(made[i]) == (i >= 5)
	_expect(_drawn(0) == RenderLook.AFTER_MAX and skipped_old, "eight alive round one fighter: %d are drawn, and the three left out are the oldest" % _drawn(0))
	# One on its fighter takes no place: five off him and one within the clear distance, off his DRAWN place (the after-images'
	# owner is read from the drawn fighter, which can be a tick behind the sim's, so a fast fighter's sim place is off his drawn one).
	host.fxv.parts.clear()
	var ax: float = host.fighter_x(0, host.alpha())
	var ay: float = host.fighter_pose(0, host.alpha()).y
	for i in range(6):
		var p := SimFxView.Part.new()
		p.type = "after"; p.life = 0.16; p.col = str(f.aura); p.face = f.face
		p.age = DT * (0.2 + 0.3 * float(i))
		p.x = SimWrap.wrap(ax - (120.0 + 30.0 * float(i) if i > 0 else RenderLook.AFTER_CLEAR.x * 0.5)); p.y = ay
		host.fxv.parts.append(p)
	host.acc = 0.0
	main.frame(0.0)
	_expect(_drawn(0) == 5 and pv._after_skip.is_empty(), "one within %.0f units of its fighter is not drawn and takes no place: the five off him are all drawn (%d)" % [RenderLook.AFTER_CLEAR.x, _drawn(0)])
	host.fxv.parts.clear()
	# A beam's tail.
	var b := SimState.Beam.new()
	b.len = 900.0; b.w = 60.0; b.life = 0.95; b.p = 1.0
	var same: bool = true
	var worst_px: float = 0.0
	for ppu in [0.25, 0.5, 0.85, 1.3, 2.0]:
		for k in range(1, 58):
			b.t = float(k) * DT
			var old: float = clampf((b.t - 0.4) / (b.life - 0.4), 0.0, 1.0) * b.len if b.t > 0.4 else 0.0
			same = same and is_equal_approx(BeamView.tail_at(b), old)
			if ppu <= 0.5:   # a beam this short on the screen is under the cap: as it was
				same = same and is_equal_approx(BeamView.tail_at(b, ppu), old)
	_expect(same, "a short beam's tail is where it always was (900 units at half a pixel a unit and wider views, bright), and a calm beam's at any size")
	b.len = 32058.0; b.life = 0.95 + 20.0 * DT
	var calm_same: bool = true
	var grows: bool = true
	for ppu in [0.25, 0.5, 0.85, 1.3, 2.0]:
		var last: float = 0.0
		for k in range(1, 78):
			b.t = float(k) * DT
			var old: float = clampf((b.t - 0.4) / (b.life - 0.4), 0.0, 1.0) * b.len if b.t > 0.4 else 0.0
			calm_same = calm_same and is_equal_approx(BeamView.tail_at(b), old)
			var now: float = BeamView.tail_at(b, ppu)
			grows = grows and now >= last and now <= old + 0.001
			worst_px = maxf(worst_px, (now - last) * ppu * b.w * VfxBeamLook.body_k(b.A, VfxBeamLook.is_short(b)) * ppu)
			last = now
	_expect(worst_px <= RenderLook.BEAM_TAIL_PX * 1.001 and grows and calm_same, "a planet-crossing beam (32,058 units): its bright tail uncovers at most %.0f pixels a tick at any zoom (the cap is %.0f; it was %.0f in one tick at 0.85 pixels a unit), only ever moves away, and its calm tail is where it always was" % [worst_px, RenderLook.BEAM_TAIL_PX, 32058.0 / (b.life - 0.4) * DT * 0.85 * 60.0 * 1.3 * 0.85])
	_runs_out()
	# Two beams that meet.
	S = host.S
	var kept: Array = S.beams
	var kept_clash = S.game.clash
	var kept_T: float = S.T
	for arm in [[0.35, 1, true, "still leaving the hands"], [0.35, 3, true, "still leaving the hands, three ticks a frame"], [1.0, 1, false, "gone out from the hands"]]:
		S.game.clash = null
		var two: Array = []
		for k in range(2):
			var m := SimState.Beam.new()
			m.A = S.fighters[k]
			m.ox = S.fighters[k].x; m.oy = S.fighters[k].y + 38.0
			m.ux = 1.0 if k == 0 else -1.0; m.len = 900.0; m.w = 60.0; m.life = 10.0; m.p = 1.0
			m.col = str(S.fighters[k].aura); m.t = float(arm[0])
			two.append(m)
		S.beams = two
		var bv: BeamView = main.pane.beams
		bv.update(S, S.fighters[0].x, 1.0)
		var before: Array = [_lit_at(bv, 0), _lit_at(bv, 1)]
		var c := SimState.Clash.new()
		c.A = S.fighters[0]; c.D = S.fighters[1]
		c.t0 = S.T + DT; c.dur = 2.0
		S.beams = []
		S.game.clash = c
		var least: float = INF
		var at_first: float = 0.0
		var step: int = int(arm[1])
		for k in range(0, 15, step):
			S.T += DT * float(step)
			bv.update(S, S.fighters[0].x, 1.0)
			var now: float = minf(_lit_at(bv, 0) / maxf(float(before[0]), 0.001), _lit_at(bv, 1) / maxf(float(before[1]), 0.001))
			at_first = now if k == 0 else at_first
			least = minf(least, now)
		if arm[2]:
			_expect(minf(before[0], before[1]) > 0.0 and least >= 0.99, "two beams that meet, %s: never drawn darker than they were (least %.2f of it)" % [arm[3], least])
		else:
			_expect(minf(before[0], before[1]) > 0.0 and at_first < 0.2, "two beams that meet, %s: they come up from dark (%.2f on the first tick)" % [arm[3], at_first])
	S.beams = kept
	S.game.clash = kept_clash
	S.T = kept_T
	print("after check %s" % ("passed" if fails == 0 else "FAILED (%d)" % fails))
	quit(0 if fails == 0 else 1)


## The strength of a beam tick by tick from age t0, s, to its end and one tick of nothing after it.
func _by_tick(b, t0: float) -> Array:
	var out: Array = []
	b.t = t0
	while b.t < b.life:
		out.append(BeamView.strength(b.t, b.life, 0.0, BeamView.whole_s(b)))
		b.t += DT
	out.append(0.0)
	return out


func _step_of(ks: Array) -> float:
	var most: float = 0.0
	for i in range(1, ks.size()):
		most = maxf(most, float(ks[i - 1]) - float(ks[i]))
	return most


func _runs_out() -> void:
	var was: bool = BeamView.runs_out
	# As Combat's 8-close fires it: 23 and a half ticks to live, near (0.47 s in all) and far (its front already old); and one of the shortest life the data allows.
	for arm in [["near", 0.47 - 23.5 * DT, 0.47], ["far", 0.34, 0.34 + 23.5 * DT], ["the shortest life", 0.1, 0.401]]:
		var b := SimState.Beam.new()
		b.len = 900.0; b.w = 60.0; b.p = 1.0; b.hw = 40.0; b.life = float(arm[2])
		BeamView.runs_out = false
		var off: Array = _by_tick(b, float(arm[1]))
		BeamView.runs_out = true
		var on: Array = _by_tick(b, float(arm[1]))
		var left: int = 0   # the ticks before its tail leaves the hand
		b.t = float(arm[1])
		while b.t < b.life and BeamView.tail_at(b) <= 0.0:
			left += 1
			b.t += DT
		print("     the beam that goes on, %s: off %s" % [arm[0], str(off.map(func(k): return snappedf(k, 0.01)))])
		print("     the beam that goes on, %s: on  %s; its tail leaves the hand at %d" % [arm[0], str(on.map(func(k): return snappedf(k, 0.01))), left])
		if arm[0] != "the shortest life":
			var lit: Array = range(left).filter(func(i): return float(arm[1]) + i * DT >= RenderLook.BEAM_RISE_S)
			_expect(lit.size() > 0 and lit.all(func(i): return on[i] == 1.0), "the beam that goes on, %s: whole until its tail leaves the hand" % arm[0])
			_expect(lit.any(func(i): return off[i] < 0.9), "... and the control, the switch off, is told apart: it falls before that")
		_expect(_step_of(on) <= 0.5, "... and no tick takes more than half of its strength, to its end (%.2f at most)" % _step_of(on))
	# Every other beam, and this one with the switch off, by the sum as it was.
	var same: bool = true
	var cases: int = 0
	for kind in [[0.0, 0.0, false, true], [30.0, 40.0, false, true], [0.0, 40.0, true, true], [30.0, 40.0, true, true], [0.0, 40.0, false, false]]:
		BeamView.runs_out = kind[3]
		for life in [0.35, 0.47, 0.95, 1.6]:
			var b := SimState.Beam.new()
			b.sv = float(kind[0]); b.hw = float(kind[1]); b.clashing = kind[2]; b.life = life
			for k in range(0, 100):
				var t: float = float(k) * DT
				var old: float = smoothstep(0.0, RenderLook.BEAM_RISE_S, t) * (1.0 if t < 0.3 else maxf(0.0, 1.0 - (t - 0.3) / (life - 0.3)))
				same = same and BeamView.strength(t, life, 0.0, BeamView.whole_s(b)) == old and BeamView.strength(t, life) == old
				cases += 1
	_expect(same and cases == 2000, "every other beam, and this one with the switch off: to the last digit as before (%d ages)" % cases)
	# On the picture.
	var S: SimState = main.host.S
	var kept: Array = S.beams
	var kept_clash = S.game.clash
	var kept_T: float = S.T
	S.game.clash = null
	var drawn: Array = []
	for on in [false, true]:
		BeamView.runs_out = on
		var b := SimState.Beam.new()
		b.A = S.fighters[0]; b.ox = S.fighters[0].x; b.oy = S.fighters[0].y + 38.0
		b.ux = 1.0; b.len = 900.0; b.w = 60.0; b.p = 1.0; b.hw = 40.0; b.life = 0.47; b.col = str(S.fighters[0].aura)
		S.beams = [b]
		var ks: Array = []
		for t in [0.29, 0.39]:
			b.t = t
			S.T += DT
			main.pane.beams.update(S, S.fighters[0].x, 1.0)
			ks.append(_lit_at(main.pane.beams, 0))
		drawn.append(ks)
	_expect(drawn[0][0] > 0.0 and drawn[0][1] < 0.7 * drawn[0][0] and drawn[1][0] == drawn[0][0] and is_equal_approx(drawn[1][1], drawn[1][0]), "it is drawn so: at 0.29 and 0.39 s %s with the switch off, %s with it on" % [str(drawn[0]), str(drawn[1])])
	S.beams = kept
	S.game.clash = kept_clash
	S.T = kept_T
	BeamView.runs_out = was


## The strength slot i of the beam view is drawn at: its body layer's own, 0 when the slot isn't drawn.
func _lit_at(bv: BeamView, i: int) -> float:
	var mi: MeshInstance3D = bv._pool[i][1]
	return float(mi.material_override.get_shader_parameter("strength")) if mi.visible else 0.0
