extends SceneTree
## Flash register check (headless): every full flash Rendering draws asks VFX's shared flash register first
## (docs/rendering/flash-sources.md; docs/legal/photosensitivity-note.md). The register weighs a flash by the area it
## covers (docs/vfx/flash-registry.md): in any 60 ticks the granted weights sum to at most 2.5 (1.0 under reduced
## flashing), the low class's to at most 1.5 (none), with at most 3 flashes of half weight or more (1) and 6 of any
## weight (3); nothing red. Through the real main scene:
## - three AI matches of 3,600 ticks, in Camera's split screen as the game runs it: those four limits hold in every
##   second of the register's log, Rendering's, VFX's and the split divider's slam flash together;
## - a close brawl: both fighters are hit every 6 ticks for 4 seconds (the tool sets the hits' times on its own
##   match). A body takes the hit's tint at most 3 times in a second and the two together at most 4 (Legal's RL-122),
##   the tint is a light one and not pure white, every hit lights the outline, and the limits hold;
## - the same with UI's Reduce flashing option on (main passes it to the register every frame): no body is tinted,
##   and the reduced limits hold;
## - the camera's scale reaches the register every frame, and Rendering's sources are weighed by what they cover;
## - the weighted rule through the host's ask: the low class's share, a guard flash taking what the low class may
##   not, the budget, a step too small to count, the two count ceilings, red refused;
## - a head flash's pulses: each swell asks; with none granted it shows once, calm;
## - UI's Reduce flashing option: the register is in its reduced mode, Rendering's low sources get nothing and its big
##   ones one a second between them; a groove's glow and char are drawn calm;
## - the divider's slam flash: the HUD's flash_fn is the host's and answers by the register (all or none);
## - Controls' two charge settings go from UI's options to the hub, a player at a time (once the hub has them);
## - a beam and a clash come and go once (one rise, one fall, nothing in between), a new beam asks the register, and
##   under reduced flashing it does not ask and is drawn calm;
## - a public page's link cannot reach the capture hook or the study route: the argument filter drops them;
## - the pan haze (off unless switched on): none at a slow pan, full within a tenth of a second of a fast one, cleared
##   after it, unmoved by a cut, and none with its switch off.
##   godot --headless --path . --script res://render/tools/flash_reg_check.gd -- [--seeds=12345,4,7] [--ticks=3600]

var seeds: Array = [12345, 4, 7]
var ticks: int = 3600
var main: Node
var fails: int = 0


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(s): return int(s))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	print("%s %s" % ["ok   " if ok else "FAIL ", what])
	if not ok:
		fails += 1


## The worst of the register's log in any 60 ticks, for its four limits: [the granted weights' sum, the low class's
## sum, the flashes of half weight or more, the flashes of any weight]. Rows are VfxFlashRegistry.log_rows().
static func _worst_window(rows: Array) -> Array:
	var ev: Array = []
	for r in rows:
		if bool(r[3]) and str(r[4]) != "below_step":
			ev.append([int(r[0]), float(r[6]), VfxFlashRegistry.LOW.has(str(r[2]))])
	var out: Array = [0.0, 0.0, 0, 0]
	for i in range(ev.size()):
		var sum: float = 0.0
		var low: float = 0.0
		var big: int = 0
		var n: int = 0
		for j in range(i, ev.size()):
			if int(ev[j][0]) >= int(ev[i][0]) + VfxFlashRegistry.WINDOW:
				break
			sum += float(ev[j][1])
			low += float(ev[j][1]) if bool(ev[j][2]) else 0.0
			big += 1 if float(ev[j][1]) >= VfxFlashRegistry.BIG_W else 0
			n += 1
		out = [maxf(out[0], sum), maxf(out[1], low), maxi(out[2], big), maxi(out[3], n)]
	return out


## Whether a worst window is inside the register's limits (the reduced ones under reduced flashing).
static func _within(w: Array, reduced: bool) -> bool:
	var R := VfxFlashRegistry
	return float(w[0]) <= (R.BUDGET_REDUCED if reduced else R.BUDGET) + 0.001 and float(w[1]) <= (0.0 if reduced else R.LOW_BUDGET) + 0.001 \
		and int(w[2]) <= (R.BIG_CAP_REDUCED if reduced else R.BIG_CAP) and int(w[3]) <= (R.RATE_CAP_REDUCED if reduced else R.RATE_CAP)


## The most of `at` (tick numbers, ascending) inside any window of 60 ticks.
static func _worst(at: Array) -> int:
	var best: int = 0
	for i in range(at.size()):
		var k: int = 0
		for j in range(i, at.size()):
			if int(at[j]) < int(at[i]) + 60:
				k += 1
			else:
				break
		best = maxi(best, k)
	return best


## How many times a series changes direction (flat steps are neither).
static func _turns(v: Array) -> int:
	var n: int = 0
	var last: int = 0
	for i in range(1, v.size()):
		var d: int = signi(int(signf(float(v[i]) - float(v[i - 1]))))
		if d != 0:
			if last != 0 and d != last:
				n += 1
			last = d
	return n


## A beam put into the tool's own match for one ask: [how many times `beam` was asked of the register, whether its
## bright form was granted, the weight it was asked with, the weight its area should give at this camera's scale]. It is
## taken out again before the sim steps.
## A match's first frames can pull the camera's zoom by more than the camera rows' 5% in a frame (GW1a's opening, 2026-11-14): step until it moves
## less than 0.2% a frame (at most 240 frames), so the register's scale and its frame-old copy are read on a steady camera. Each frame runs one
## tick (the register copies the scale as it consumes a tick's events), so the last frame leaves the copy current, as the rows' one frame did.
func _settle(host: SimHost) -> void:
	for k in range(240):
		var was: float = host.vfx.px_per_unit
		host.acc = SimConst.DT * 0.9999
		main.frame(SimConst.DT)
		if was > 0.0 and absf(host.vfx.px_per_unit - was) < 0.002 * was:
			return


func _beam_asks(host: SimHost) -> Array:
	var before: int = _rows_of(host, "beam")
	var b := SimState.Beam.new()
	b.A = host.S.fighters[0]
	b.col = host.S.fighters[0].aura
	b.len = 3000.0
	b.w = 33.0
	host.S.beams.append(b)
	host._ask_beams()
	var rows: Array = host.vfx.flashes.log_rows()
	var res: Array = [_rows_of(host, "beam") - before, host.beam_flash(b), float(rows[-1][6]) if _rows_of(host, "beam") > before else 0.0, host.vfx.flashes.weight_of("beam", host.beam_px(b.len, b.w, 0.0, b.A))]
	host.S.beams.erase(b)
	host._ask_beams()
	return res


func _rows_of(host: SimHost, source: String) -> int:
	var n: int = 0
	for row in host.vfx.flashes.log_rows():
		if str(row[2]) == source:
			n += 1
	return n


func _run() -> void:
	await process_frame
	main.started = true
	var host: SimHost = main.host
	var cyan := Color(0.4, 0.8, 1.0)
	# 1. Real matches, in the split screen (a tool's main has one view until a compositor is attached): UI's divider
	# flashes when a slam shuts the split, and asks the register through the host.
	var view := SplitView.new()
	main.add_child(view)
	view.attach(main)
	for seed in seeds:
		main.start_match(seed, {"p1": true, "p2": true}, {"horde": false})
		var reg: VfxFlashRegistry = host.vfx.flashes
		var slams: int = 0
		var slam_was: float = 0.0
		while host.ticks < ticks:
			main.frame(1.0 / 60.0)
			var slam_now: float = float(main._split_record().get("slam", 0.0))
			if slam_now > 0.5 and slam_was <= 0.5:
				slams += 1
			slam_was = slam_now
		var sm: Dictionary = reg.summary()
		var mine: Array = []
		for src in ["body_hit", "head_flash", "guard_flash", "cue_flare", "beam", "beam_clash"]:
			mine.append("%s %d and %d" % [src, int(sm.granted_by.get(src, 0)), int(sm.refused_by.get(src, 0))])
		var ww: Array = _worst_window(reg.log_rows())
		_expect(_within(ww, false) and float(sm.worst_weight_running) <= VfxFlashRegistry.BUDGET + 0.001 and reg.log.size() < VfxFlashRegistry.LOG_MAX, "seed %d, %d ticks: in every second the granted weights sum to at most 2.5 (worst %.2f) and the low class's to 1.5 (%.2f), with at most 3 flashes of half weight or more (%d) and 6 of any (%d); %d granted, %d refused" % [seed, host.ticks, ww[0], ww[1], ww[2], ww[3], int(sm.granted), int(sm.refused)])
		print("     Rendering's, granted and refused: %s" % "; ".join(mine))
		print("     the divider's slam flash (UI's): %d slams, %d granted and %d refused" % [slams, int(sm.granted_by.get("divider_slam", 0)), int(sm.refused_by.get("divider_slam", 0))])
	view.detach()   # one view for the rest, as after F9 (the panes stay in the compositor's viewports, so it stays in the tree)
	# 2 and 3. A close brawl: both fighters are hit every 6 ticks, three ticks apart, for 4 seconds; then the same
	# under reduced flashing. Legal's ceilings (RL-122): a body is tinted at most 3 times in a second, the two together
	# at most 4, and the tint is not pure white.
	for reduced in [false, true]:
		main.start_match(4, {"p1": true, "p2": true}, {"intro": "skip", "horde": false})
		main.ui_hud.set_option("reduce_flashing", reduced)   # UI's option: main gives it to the register every frame
		var S: SimState = host.S
		var views: Array = [main.pane.fighter_views[0], main.pane.fighter_views[1]]
		var tint_at: Array = [[], []]   # per body: the ticks it took the tint
		var both_at: Array = []
		var edges: int = 0              # frames an outline was lit
		var hits: int = 0
		var was: Array = [false, false]
		var mix: float = 0.0
		for k in range(240):
			for i in range(2):
				if (k + 3 * i) % 6 == 0:
					S.fighters[i].hurtT = S.T   # the tool's own match: a hit lands now
					hits += 1
			main.frame(1.0 / 60.0)
			for i in range(2):
				var v: FighterView = views[i]
				if v._flash and not was[i]:
					tint_at[i].append(host.ticks)
					both_at.append(host.ticks)
				was[i] = v._flash
				if v._edge:
					edges += 1
				if v.anim_body != null:
					var hm = (v.anim_body.mi.material_override as ShaderMaterial).get_shader_parameter("hit_mix")
					mix = maxf(mix, float(hm) if hm != null else 0.0)
		main.ui_hud.set_option("reduce_flashing", false)
		var w2: Array = _worst_window(host.vfx.flashes.log_rows())
		if reduced:
			_expect(tint_at[0].is_empty() and tint_at[1].is_empty() and edges > 0 and _within(w2, true), "UI's Reduce flashing on, %d hits in 4 seconds on two bodies: neither is tinted, the outlines light (%d frames), and the reduced limits hold (weights %.2f, %d flashes in the worst second)" % [hits, edges, w2[0], w2[3]])
		else:
			_expect(_worst(tint_at[0]) <= RenderLook.HIT_TINT_BODY and _worst(tint_at[1]) <= RenderLook.HIT_TINT_BODY and _worst(both_at) <= RenderLook.HIT_TINT_ALL and not both_at.is_empty() and both_at.size() < hits, "a close brawl, %d hits in 4 seconds on two bodies: a body is tinted at most 3 times in a second (%d and %d) and the two together at most 4 (%d); %d tints in all" % [hits, _worst(tint_at[0]), _worst(tint_at[1]), _worst(both_at), both_at.size()])
			_expect(edges > 0 and _within(w2, false) and (mix == 0.0 or is_equal_approx(mix, RenderLook.HIT_TINT)) and RenderLook.HIT_TINT < 1.0, "... every hit lights the outline (%d frames), a granted one tints the body %.0f%% of the way to white and no further, and the register's limits hold (weights %.2f, %d flashes in the worst second)" % [edges, 100.0 * RenderLook.HIT_TINT, w2[0], w2[3]])
	# 4. The rule for Rendering's sources, on a fresh register.
	main.start_match(4, {"p1": true, "p2": true}, {"intro": "skip", "horde": false})
	main.frame(1.0 / 60.0)
	_settle(host)   # on a steady camera: the opening can pull the zoom more than 5% in a frame
	# A frame consumes its tick's events (where the register takes the scale) before its render sets the scale: the register holds the scale the
	# frame before set. One more frame, and it must hold exactly that.
	var ppu_set: float = host.vfx.px_per_unit
	host.acc = SimConst.DT * 0.9999
	main.frame(SimConst.DT)
	# The camera's scale reaches the register, and Rendering's sources are weighed by what they cover.
	var reg4: VfxFlashRegistry = host.vfx.flashes
	var want_ppu: float = 768.0 * float(host.camera(1.0).z) / 720.0
	_expect(absf(host.vfx.px_per_unit - want_ppu) < 0.05 * want_ppu and is_equal_approx(reg4.ppu, ppu_set), "the camera's scale reaches the register every frame: %.2f pixels a world unit at 1024 by 768 (the reference camera's %.2f)" % [reg4.ppu, want_ppu])
	var ppu_was: float = reg4.ppu
	reg4.ppu = 1.3   # the close framing VFX's own estimates are for
	var wts: Array = [reg4.weight_of("body_hit", host.flash_px(RenderLook.FLASH_BODY_AREA * FighterView.HEIGHT * FighterView.HEIGHT)), reg4.weight_of("head_flash", host.flash_px(PI * RenderLook.FLASH_HEAD_R * RenderLook.FLASH_HEAD_R)),
		reg4.weight_of("guard_flash", host.flash_px(RenderLook.GUARD_SIZE.x * RenderLook.GUARD_SIZE.y * RenderLook.FLASH_GUARD_FILL)), reg4.weight_of("beam", host.beam_px(3000.0, 60.0)), reg4.weight_of("beam", host.beam_px(3000.0, 33.0) * 0.0 + host.beam_px(40.0, 33.0))]
	reg4.ppu = 0.3   # a wide framing: the same beam is a thin strip
	var w_far: float = reg4.weight_of("beam", host.beam_px(3000.0, 33.0))
	reg4.ppu = ppu_was
	_expect(absf(wts[0] - 0.17) < 0.03 and absf(wts[1] - 0.07) < 0.02 and absf(wts[2] - 0.2) < 0.03 and wts[3] == 1.0 and wts[4] < 0.3 and w_far < 0.5, "at the close framing a body's white weighs %.2f, a head flash %.2f and a guard flash %.2f (VFX's estimates: 0.17, 0.07, 0.2); a tier 4 beam weighs %.0f, a short one %.2f, and a beam seen from far %.2f" % [wts[0], wts[1], wts[2], wts[3], wts[4], w_far])
	# The weighted rule through the host's ask, with areas given (A is a full-weight area; the register's clock is stepped by hand so the match adds nothing).
	var A: float = VfxFlashRegistry.AREA_FULL
	var a: bool = host.ask_flash("cue_flare", cyan, A, 0.5)             # low, weight 1
	var b: bool = host.ask_flash("body_hit", Color.WHITE, A, 0.5)       # low, weight 1: over the low class's 1.5
	var c: bool = host.ask_flash("head_flash", cyan, 0.5 * A, 0.5)      # low, weight 0.5: the low class is now full
	var d: bool = host.ask_flash("body_hit", Color.WHITE, 0.05 * A, 0.5)   # low, weight 0.05: refused
	var e: bool = host.ask_flash("guard_flash", cyan, 0.5 * A, 0.25)    # not low: it takes what the low class may not (sum 2.0)
	var f: bool = host.ask_flash("beam", cyan, A, 0.6)                  # weight 1: over the budget of 2.5
	var sum0: float = reg4.sum_in_window()
	var g: bool = host.ask_flash("beam", cyan, A, 0.05)                 # a step under a tenth: not a flash, costs nothing
	_expect(a and not b and c and not d and e and not f and g and is_equal_approx(sum0, 2.0) and is_equal_approx(reg4.sum_in_window(), 2.0), "by weight: the low class takes 1.5 and no more, a perfect block's guard flash takes what the low class may not, a full flash over the budget of 2.5 is refused, and a step under a tenth costs nothing (%s %s %s %s %s %s %s; the second holds %.1f)" % [a, b, c, d, e, f, g, reg4.sum_in_window()])
	for k in range(61):
		reg4.begin_tick(false)
	var small: Array = []
	for k in range(7):
		small.append(host.ask_flash("guard_flash", cyan, 0.1 * A, 0.25))
	for k in range(61):
		reg4.begin_tick(false)
	var big: Array = []
	for k in range(4):
		big.append(host.ask_flash("guard_flash", cyan, 0.5 * A, 0.25))
	_expect(small == [true, true, true, true, true, true, false] and big == [true, true, true, false], "by count: six small flashes in a second and no seventh; three of half weight or more and no fourth (%s, %s)" % [str(small), str(big)])
	for k in range(61):
		reg4.begin_tick(false)
	_expect(not host.ask_flash("cue_flare", Color(1.0, 0.2, 0.15), 0.2 * A, 0.5) and host.ask_flash("cue_flare", cyan, 0.2 * A, 0.5), "a red flare is refused and a cyan one is granted")
	var low_ok: bool = true
	for src in ["body_hit", "head_flash", "cue_flare"]:
		low_ok = low_ok and VfxFlashRegistry.LOW.has(src)
	_expect(low_ok and VfxFlashRegistry.LOW.has("divider_slam") and not VfxFlashRegistry.LOW.has("guard_flash") and not VfxFlashRegistry.LOW.has("beam"), "the register lists the body's white, head flashes, cue flares and the divider's slam as low, and not the guard flash or a beam")
	# 5. A head flash's pulses.
	var fv: FlashView = main.pane.fighter_views[0].flash_view
	var asked: Array = []
	fv.pulses_fn = func(n: int, _col: Color) -> int:
		asked.append(n)
		return 0
	fv._start("danger", host.S.T, NAN)
	_expect(asked == [3] and fv._calm() and fv._pulses() == 1, "a head flash asks for each of its pulses (%s); with none granted it shows once, calm" % str(asked))
	fv._end()
	fv.pulses_fn = func(_n: int, _col: Color) -> int: return 2
	fv._start("danger", host.S.T + 10.0, NAN)
	_expect(not fv._calm() and fv._pulses() == 2, "with two of three granted it swells twice")
	fv._end()
	fv.pulses_fn = main._flash_pulses
	# 6. UI's Reduce flashing option puts the register in its reduced mode, and Rendering's sources obey it.
	main.start_match(4, {"p1": true, "p2": true}, {"intro": "skip", "horde": false})
	main.ui_hud.set_option("reduce_flashing", true)
	for k in range(3):
		main.frame(1.0 / 60.0)
	var r_on: bool = host.vfx.reduced_flashing and host.vfx.flashes.reduced
	var tm: ShaderMaterial = main.pane.planet._terrain_mat
	var calm_on: Array = [tm.get_shader_parameter("heat_gain"), tm.get_shader_parameter("char_gain")]
	var ease_on: Array = [tm.get_shader_parameter("calm_ease"), tm.get_shader_parameter("crater_now"), host.S.T]
	var low_none: bool = not host.ask_flash("body_hit") and not host.ask_flash("head_flash", cyan) and not host.ask_flash("cue_flare", cyan)
	var big_one: bool = host.ask_flash("guard_flash", cyan) and not host.ask_flash("beam", cyan) and not host.ask_flash("beam_clash")
	_expect(r_on and low_none and big_one, "UI's Reduce flashing option puts the register in its reduced mode: no body white, head flash or cue flare, and one big flash a second (a guard flash granted, then a beam and a clash refused)")
	main.ui_hud.set_option("reduce_flashing", false)
	for k in range(3):
		main.frame(1.0 / 60.0)
	_expect(not host.vfx.reduced_flashing and not host.vfx.flashes.reduced, "... and the register is back to its full budget with the option off")
	_expect(calm_on == [RenderLook.HEAT_CALM, RenderLook.CHAR_CALM] and tm.get_shader_parameter("heat_gain") == 1.0 and tm.get_shader_parameter("char_gain") == 1.0, "under it a groove's glow and char are drawn calm (%s of their strength), and at full strength again with it off" % str(calm_on))
	_expect(ease_on[0] == 1.0 and ease_on[1] != null and is_equal_approx(float(ease_on[1]), float(ease_on[2])) and tm.get_shader_parameter("calm_ease") == 0.0 and tm.get_shader_parameter("crater_calm_s") == RenderLook.CRATER_CALM_S, "under it a new crater's colours spread in over %.1f s (the ground shader's calm ease is on and its clock is the match's time); with it off they are there at once, as ever" % RenderLook.CRATER_CALM_S)
	# 6c. A ground material made again mid-session (a new arena length: the pane's build makes its materials again) while Reduce
	# flashing is on takes the calm at once. set_calm sets the calm only when it changes, so a new material kept the shader's defaults
	# (glow and char at full strength, a new crater's colours at once) until the option was next turned (calm-rebuild, 2026-12-09).
	main.ui_hud.set_option("reduce_flashing", true)
	for k in range(3):
		main.frame(1.0 / 60.0)
	var pv6: PlanetView = main.pane.planet
	var tm_old: ShaderMaterial = pv6._terrain_mat
	pv6._built_nc = -1   # as a new arena length: the next build makes the ground's materials again
	main.start_match(4, {"p1": true, "p2": true}, {"intro": "skip", "horde": false})
	for k in range(3):
		main.frame(1.0 / 60.0)
	var tm_new: ShaderMaterial = main.pane.planet._terrain_mat
	var re_on: Array = [tm_new.get_shader_parameter("heat_gain"), tm_new.get_shader_parameter("char_gain"), tm_new.get_shader_parameter("calm_ease")] if tm_new != null else []
	_expect(main.pane.planet == pv6 and tm_new != null and tm_new != tm_old and re_on == [RenderLook.HEAT_CALM, RenderLook.CHAR_CALM, 1.0], "a ground material made again while Reduce flashing is on is calm at once (glow, char, crater ease: %s), not the shader's defaults until the option next changes" % str(re_on))
	main.ui_hud.set_option("reduce_flashing", false)
	for k in range(3):
		main.frame(1.0 / 60.0)
	_expect(tm_new.get_shader_parameter("heat_gain") == 1.0 and tm_new.get_shader_parameter("char_gain") == 1.0 and tm_new.get_shader_parameter("calm_ease") == 0.0, "... and at full strength again with it off")
	# 6b. A flash's size off the plane: only in a match with depth on.
	var area: float = PI * RenderLook.FLASH_HEAD_R * RenderLook.FLASH_HEAD_R
	var flat: Array = [host.vfx.cam_dist, host.flash_px(area), host.flash_px(area, -1000.0), host.vfx.clear_query.is_valid()]
	main.start_match(4, {"p1": true, "p2": true}, {"intro": "skip", "depth": true, "horde": false})
	for k in range(3):
		main.frame(1.0 / 60.0)
	_settle(host)   # the register's distance is the frame before's: on a steady camera it's within the 5%
	var d_cam: float = host.vfx.cam_dist
	var on_plane: float = host.flash_px(area)
	var behind: float = host.flash_px(area, -1012.0)
	var front_px: float = host.flash_px(area, 150.0)
	var d_reg: float = host.vfx.flashes.cam_dist   # the register's copy is the frame before's
	var share: float = pow(d_reg / (d_reg + 1012.0), 2.0)
	_expect(flat[0] == 0.0 and flat[1] == flat[2] and not flat[3], "with depth off the camera's distance is not given, a flash off the plane is weighed as on it, and VFX's clear query is not set")
	_expect(host.S.depthOn and d_cam > 100.0 and absf(d_reg - d_cam) < 0.05 * d_cam and absf(behind / on_plane - share) < 0.01 and front_px > on_plane and host.vfx.clear_query.is_valid(), "with depth on Rendering's flashes are weighed by the pixels they cover at their fighter's depth (the camera is %.0f units from the plane: a head flash in the middle street is %.2f of its size on the plane, one at the near kerb %.2f), and the clear query is set" % [d_cam, behind / on_plane, front_px / on_plane])
	main.start_match(4, {"p1": true, "p2": true}, {"intro": "skip", "horde": false})
	for k in range(3):
		main.frame(1.0 / 60.0)
	_expect(host.vfx.cam_dist == 0.0 and not host.vfx.clear_query.is_valid(), "... and both are unset again in the next match without depth")
	# 7. The split divider's slam flash (UI draws it and asks once as a slam begins): the HUD's flash_fn is the host's.
	main.start_match(4, {"p1": true, "p2": true}, {"intro": "skip", "horde": false})
	main.frame(1.0 / 60.0)
	var hf: Callable = main.ui_hud.flash_fn
	var s_room: float = float(hf.call("divider_slam", 0.9, 0.02)) if hf.is_valid() else -1.0
	host.ask_flash("beam", cyan)
	host.ask_flash("beam", cyan)
	var s_full: float = float(hf.call("divider_slam", 0.9, 0.02)) if hf.is_valid() else -1.0
	var logged: int = 0
	for row in host.vfx.flashes.log_rows():
		if str(row[2]) == "divider_slam":
			logged += 1
	_expect(s_room == 1.0 and s_full == 0.0 and logged == 2, "the divider's slam flash asks the register through the HUD's flash_fn: all of it with room in the second, none with the second full (%.1f, %.1f); both asks are in the register's log" % [s_room, s_full])
	# 8. Controls' two charge settings, from UI's options to the hub, a player at a time.
	var hub: Object = host.hub
	if hub.has_method("set_latch_charge") and hub.has_method("set_charges_off") and hub.has_method("latch_charge_of") and hub.has_method("charges_off_of"):
		var read: Callable = func() -> Array:
			return [bool(hub.call("latch_charge_of", 0)), bool(hub.call("latch_charge_of", 1)), bool(hub.call("charges_off_of", 0)), bool(hub.call("charges_off_of", 1))]
		var at0: Array = read.call()
		main.ui_hud.set_option("latch_charge", true)
		main.ui_hud.set_option("charges_off_p2", true)
		var at1: Array = read.call()
		main.ui_hud.set_option("latch_charge", false)
		main.ui_hud.set_option("charges_off_p2", false)
		main.ui_hud.set_option("latch_charge_p2", true)
		main.ui_hud.set_option("charges_off", true)
		var at2: Array = read.call()
		main.ui_hud.set_option("latch_charge_p2", false)
		main.ui_hud.set_option("charges_off", false)
		_expect(at0 == [false, false, false, false] and at1 == [true, false, false, true] and at2 == [false, true, true, false] and read.call() == at0, "Latched charge and Charges off go from UI's options to the hub for the player who set them, and off again (%s, %s)" % [str(at1), str(at2)])
	else:
		print("note  the hub has no set_latch_charge and set_charges_off yet (Controls' are not committed): UI's two charge settings are read and not passed on")
	# 9. A beam and a clash come and go once.
	var bs: Array = []
	var cs: Array = []
	for k in range(0, 100):
		bs.append(BeamView.strength(float(k) * SimConst.DT, 0.95))
		cs.append(BeamView.clash_strength(float(k) * SimConst.DT, 1.6))
	_expect(_turns(bs) == 1 and is_equal_approx(bs.max(), 1.0) and bs[0] == 0.0 and bs[57] == 0.0 and bs[1] < 0.2, "a beam's strength rises once and falls once (%d turn, peak %.2f, %.2f on its first tick, nothing at its end)" % [_turns(bs), bs.max(), bs[1]])
	_expect(_turns(cs) == 1 and is_equal_approx(cs.max(), 1.0) and cs[0] == 0.0 and cs[96] == 0.0, "a clash's flare and beams rise once and fall once (%d turn, peak %.2f)" % [_turns(cs), cs.max()])
	main.start_match(4, {"p1": true, "p2": true}, {"intro": "skip", "horde": false})
	main.frame(1.0 / 60.0)
	var asked_normal: Array = _beam_asks(host)
	main.ui_hud.set_option("reduce_flashing", true)
	for k in range(3):
		main.frame(1.0 / 60.0)
	var asked_reduced: Array = _beam_asks(host)
	main.ui_hud.set_option("reduce_flashing", false)
	for k in range(3):
		main.frame(1.0 / 60.0)
	_expect(asked_normal[0] == 1 and asked_normal[1] == true and float(asked_normal[3]) > 0.0 and is_equal_approx(float(asked_normal[2]), float(asked_normal[3])) and asked_reduced[0] == 0 and asked_reduced[1] == false, "a new beam asks the register with its own weight and is granted its bright form; under UI's Reduce flashing it does not ask and is drawn calm (%s, %s)" % [str(asked_normal), str(asked_reduced)])
	# 10. The pan haze, fed this pane's camera a tick at a time (the sim does not move: the time is passed in).
	var pw: PaneWorld = main.pane
	var vp := Vector2(1280.0, 720.0)
	_expect(not RenderLook.PAN_HAZE_DEFAULT and not PaneWorld.pan_haze_on, "the pan haze ships off: a game started with no switch has none")
	PaneWorld.pan_haze_on = true   # as --panhaze
	var wide: float = 2.0 * pw.cam_rig.half_width(vp.x)
	var x: float = 5000.0
	var t: float = 100.0
	pw._pan_haze(host, t, x, vp)
	var slow_max: float = 0.0
	for k in range(60):   # 0.2 of a screen width a second
		t += 1.0
		x += 0.2 * wide * SimConst.DT
		pw._pan_haze(host, t, x, vp)
		slow_max = maxf(slow_max, pw.pan_haze)
	var fast: Array = []
	for k in range(12):   # two screen widths a second
		t += 1.0
		x += 2.0 * wide * SimConst.DT
		pw._pan_haze(host, t, x, vp)
		fast.append(pw.pan_haze)
	var sent: bool = is_equal_approx(pw.mats._haze, pw.pan_haze)
	t += 1.0
	pw._pan_haze(host, t, x + 5.0 * wide, vp)   # a cut: five screen widths in a tick
	var after_cut: float = pw.pan_haze
	x += 5.0 * wide
	var still: Array = []
	for k in range(60):
		t += 1.0
		pw._pan_haze(host, t, x, vp)
		still.append(pw.pan_haze)
	_expect(slow_max == 0.0 and fast[5] >= 0.99 and _turns(fast) == 0 and sent, "the pan haze: none at a fifth of a screen width a second, full within 6 ticks of two a second, and the materials have it (%.2f, %.2f)" % [slow_max, fast[5]])
	_expect(after_cut == fast[11] and still[59] == 0.0 and still[20] > 0.0 and _turns(still) == 0, "... a cut leaves it as it was (%.2f), and it clears in one fall once the camera stands (%.2f after 20 ticks, %.2f after 60)" % [after_cut, still[20], still[59]])
	PaneWorld.pan_haze_on = false
	for k in range(12):
		t += 1.0
		x += 2.0 * wide * SimConst.DT
		pw._pan_haze(host, t, x, vp)
	_expect(pw.pan_haze == 0.0, "... and with its switch off there is none")
	PaneWorld.pan_haze_on = RenderLook.PAN_HAZE_DEFAULT
	# 10a. The ground's steps held while the split screen is open (RenderLook.CALM_SPLIT_ON): only under Reduce flashing, as far as the split is, and none in one view.
	var gm: ShaderMaterial = pw.planet._terrain_mat
	var held: Callable = func() -> Array: return [float(gm.get_shader_parameter("calm_step")), float(gm.get_shader_parameter("calm_part"))]
	var split_was: bool = PlanetView.calm_split_on
	PlanetView.calm_split_on = true   # as --calmsplit
	pw.planet.set_calm(true)
	pw.planet.set_apart(0.0)
	var one_view: Array = held.call()
	pw.planet.set_apart(0.4)
	var opening: Array = held.call()
	pw.planet.set_apart(1.0)
	var opened: Array = held.call()
	pw.planet.set_calm(false)
	var all_effects: Array = held.call()
	pw.planet.set_calm(true)
	PlanetView.calm_split_on = false
	pw.planet.set_apart(1.0)
	var switched_off: Array = held.call()
	_expect(one_view[0] == 0.0 and is_equal_approx(opening[0], RenderLook.CALM_STEP) and is_equal_approx(opening[1], 0.4) and is_equal_approx(opened[0], RenderLook.CALM_STEP) and opened[1] == 1.0,
		"the calm ground of the open split: none in one view (cap %.2f), as far as the split is while it opens (%.2f), whole once open (%.2f)" % [one_view[0], opening[1], opened[1]])
	_expect(all_effects[0] == 0.0 and switched_off[0] == 0.0, "... and none with Reduce flashing off (cap %.2f) or with its switch off (%.2f)" % [all_effects[0], switched_off[0]])
	PlanetView.calm_split_on = split_was
	pw.planet.set_apart(0.0)
	pw.planet.set_calm(PaneWorld.flash_calm)
	# 10a2. The ground's light and dark closer together while a thrown fighter goes fast (RenderLook.CALM_THROW): it comes with the blow, goes back as he slows, and an ordinary knock has none of it.
	var TF = host.S.fighters[1]
	var tf_was: Array = [TF.x, TF.y, TF.state, host.S.tick]
	var runs: Callable = func(speeds: Array) -> Array:   # what the ground wears, tick by tick, as he's carried along at these speeds
		var out: Array = []
		for v in speeds:
			host.S.tick += 1
			TF.x = SimWrap.wrap(TF.x + float(v) * SimConst.DT)
			pw.planet.set_run(pw._throw_calm(host.S), PaneWorld._run_mid)
			out.append((gm.get_shader_parameter("calm_run") as Vector2).x)
		return out
	pw.planet.set_calm(true)
	TF.state = "idle"
	var stands: Array = runs.call([0.0, 4000.0])
	TF.state = "launched"
	var knock: Array = runs.call([RenderLook.CALM_THROW_SPEED.x * 0.9, RenderLook.CALM_THROW_SPEED.x * 0.9])
	var flung: Array = runs.call([4000.0, 4000.0])
	var tone: float = (gm.get_shader_parameter("calm_run") as Vector2).y
	var slows: Array = runs.call(range(90).map(func(q: int) -> float: return maxf(4000.0 - 60.0 * float(q), 0.0)))
	pw.planet.set_calm(false)
	var full_look: Array = runs.call([4000.0, 4000.0])
	_expect(stands.max() == 0.0 and knock.max() == 0.0 and is_equal_approx(flung[0], RenderLook.CALM_THROW) and tone > 0.05 and tone < 0.9, "a thrown fighter's ground: none for one who flies himself (%.2f) or takes an ordinary knock (%.2f), all of it from the throw's first tick (%.2f, toward %.2f)" % [stands.max(), knock.max(), flung[0], tone])
	_expect(slows[89] == 0.0 and _turns(slows) == 0 and is_equal_approx(slows[20], RenderLook.CALM_THROW), "... it goes back once, as he slows (%.2f after 20 ticks, %.2f after 60, %.2f after 90)" % [slows[20], slows[60], slows[89]])
	_expect(is_equal_approx(full_look[1], RenderLook.CALM_THROW_FULL) and RenderLook.CALM_THROW_FULL < RenderLook.CALM_THROW, "... and it's the weaker one with Reduce flashing off (%.2f)" % full_look[1])
	TF.x = tf_was[0]
	TF.y = tf_was[1]
	TF.state = tf_was[2]
	host.S.tick = tf_was[3]
	pw.planet.set_run(0.0, 0.0)
	pw.planet.set_calm(PaneWorld.flash_calm)
	# 10b. The whip haze (RenderLook.PAN_WHIP): off since 2026-10-18; when PAN_WHIP_ON brings it back, in every match, with
	# the whole town's switch off.
	for k in range(60):   # the camera stands: what the tests above left of it clears
		t += 1.0
		pw._pan_haze(host, t, x, vp)
	var w_rush: float = 0.0
	for k in range(60):   # a rush: a screen width a second
		t += 1.0
		x += 1.0 * wide * SimConst.DT
		pw._pan_haze(host, t, x, vp)
		w_rush = maxf(w_rush, pw.pan_whip)
	var w_fast: Array = []
	for k in range(12):   # a whip: four screen widths a second
		t += 1.0
		x += 4.0 * wide * SimConst.DT
		pw._pan_haze(host, t, x, vp)
		w_fast.append(pw.pan_whip)
	var w_sent: bool = is_equal_approx(pw.mats._haze_whip, pw.pan_whip) and pw.pan_haze == 0.0
	t += 1.0
	pw._pan_haze(host, t, x + 5.0 * wide, vp)
	var w_cut: float = pw.pan_whip
	x += 5.0 * wide
	var w_still: Array = []
	for k in range(60):
		t += 1.0
		pw._pan_haze(host, t, x, vp)
		w_still.append(pw.pan_whip)
	if RenderLook.PAN_WHIP_ON:
		_expect(w_rush == 0.0 and w_fast[5] >= 0.99 and _turns(w_fast) == 0 and w_sent, "the whip haze is on, with the whole town's off: none in a rush of a screen width a second, whole within 6 ticks of four, and the materials have it (%.2f, %.2f)" % [w_rush, w_fast[5]])
		_expect(w_cut == w_fast[11] and w_still[20] > 0.0 and w_still[59] == 0.0 and _turns(w_still) == 0, "... a cut leaves it as it was (%.2f), and it clears in one fall once the camera stands (%.2f after 20 ticks, %.2f after 60)" % [w_cut, w_still[20], w_still[59]])
	else:
		_expect(w_rush == 0.0 and float(w_fast.max()) == 0.0 and w_cut == 0.0 and float(w_still.max()) == 0.0 and w_sent, "the whip haze is off (2026-10-18): none in a rush, in a whip of four screen widths a second or after a cut (%.2f), and the materials have none" % float(w_fast.max()))
	var wm_ok: bool = true
	for m in [main.planet._front_mat, main.planet._bld_mat]:
		if m == null or not is_equal_approx(float(m.get_shader_parameter("pan_whip_mix")), RenderLook.PAN_WHIP_MIX):
			wm_ok = false
	_expect(wm_ok, "... and both building materials (the front row's and the other rows') hold RenderLook.PAN_WHIP_MIX")
	# 11. A public page's link cannot reach the capture hook or the study route (they start with no notice).
	var pub: Dictionary = main.gate_args({"flashcap": "1", "study": "zip", "nointro": "1", "sky": "night", "skymood": "1,1,1", "staticsky": "1", "skyreact": "1", "panhaze": "1", "nopanhaze": "1"}, false)
	var loc: Dictionary = main.gate_args({"flashcap": "1", "study": "zip", "nointro": "1"}, true)
	var named: bool = true
	for k in main.LOCAL_ONLY_ARGS:
		named = named and main.URL_ARGS.has(k)
	_expect(not pub.has("flashcap") and not pub.has("study") and not pub.has("nointro") and pub.size() == 3 and loc.size() == 3 and named, "on a public page the capture hook, the study route, nointro and the sky's debug holds are dropped from the arguments and the look switches stay (%s); on a local host all are kept" % str(pub.keys()))
	_expect(not UiHud.page_is_local("127.0.0.2", "http:") and not UiHud.page_is_local("example.org", "https:") and UiHud.page_is_local("127.0.0.1", "http:") and UiHud.page_is_local("localhost", "http:"), "UI's rule for a local host, which the filter follows: 127.0.0.1 and localhost are, another address is not")
	print("flash register check %s" % ("passed" if fails == 0 else "FAILED (%d)" % fails))
	quit(0 if fails == 0 else 1)
