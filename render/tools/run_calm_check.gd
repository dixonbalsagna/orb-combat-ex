extends SceneTree
## run_calm check (docs/rendering/pending/run-calm/): the game's main scene, headless, plays a player through a Pile-On on the pads and reads how much of the calm the ground, its cover and the trees
## are really given, every frame:
## 1. there is none before a pack body is in the picture; from then on it comes, all of it within RenderLook.RUN_CALM_IN_S, at any pace: it is whole before the players run;
## 2. it never rises faster than over RUN_CALM_IN_S nor falls faster than over RUN_CALM_OUT_S, so no frame of it can be seen;
## 3. it stays as it is through a run and through stop-and-go (a second's run, a second's rest, five times);
## 4. it stays RUN_CALM_HOLD_S after the last of the pack has left the picture, and then goes;
## 5. there is none one on one but with the calm a fast view has already (calm_town), none with Reduce flashing off, with the switch off, or without calm_town; the trees, the houses and the sky never get any;
## 6. a hard throw brings it one on one: all of it within RUN_CALM_THROW_S of the blow, on dug earth as well, and it stays while the view is fast; a lighter one brings none; a Pile-On leaves dug earth alone; the plants
##    and the rocks go one way only: none lights up at the blow and sinks again as the view gets fast (it did, 2026-12-26);
## 7. the sim is the same with the switch on and off.
##   godot --headless --path . --script res://render/tools/run_calm_check.gd
## --none: the switch is off throughout: the rows that ask for it must fail. --snap: row 2 alone, held to a tenth of the pace, must fail. --late: row 6 alone, with the throw's calm waiting for the view, must fail. --high: row 6 alone, with the plants
## and the rocks going toward their ground's middle tone at the blow, must fail.
## Exits 0 when every check passes.

var main: Node
var bad: int = 0
var none: bool = false
var snap: bool = false
var late: bool = false
var high: bool = false


func _initialize() -> void:
	none = OS.get_cmdline_user_args().has("--none")
	snap = OS.get_cmdline_user_args().has("--snap")
	late = OS.get_cmdline_user_args().has("--late")
	high = OS.get_cmdline_user_args().has("--high")
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	vpn.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _say(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		bad += 1


## The share a material is given: 0 when it has never been sent one, -1 when there is no such material.
func _share(m: ShaderMaterial) -> float:
	if m == null:
		return -1.0
	var v = m.get_shader_parameter("calm_pace")
	return 0.0 if v == null else float(v)


## A match of so many ticks for two players, who come together first and then run the same way while `runs` says so (tick -> bool), the pack fights as
## it does until tick `gone`, when it is taken off the field for good. Returns what the ground wore a tick and what the rows ask.
func _play(ticks: int, runs: Callable, horde: bool, switch_on: bool, reduce: bool, town: bool = true, throw_at: int = -1, hard: float = 1700.0, gone: int = 100000) -> Dictionary:
	var most: float = RenderLook.RUN_CALM if horde else RenderLook.RUN_CALM_FAST
	main.ui_hud.opts["reduce_flashing"] = reduce
	main.start_match(12345, {"p1": false, "p2": false}, {"horde": horde, "planet": 7, "touch": 3})
	RenderSeeThrough.calm = town
	RenderSeeThrough.run = switch_on and not none
	var pw: PaneWorld = main.pane
	var P: PlanetView = pw.planet
	var S: SimState = main.host.S
	var out: Dictionary = {"share": [], "pace": [], "up": 0.0, "down": 0.0, "stray": 0, "apart": 0.0, "sum": "", "dug": [], "fast": [], "off": 0.0, "sent": 0.0, "low": [], "seen": [], "run": []}
	var last: float = 0.0
	var at: float = pw.view_cam_x
	for t in range(ticks):
		var i := SimIntent.new()
		var k := SimIntent.new()
		var gap: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)
		i.mx = 1.0 if runs.call(t) else 0.0
		k.mx = i.mx if absf(gap) < 160.0 or t >= 400 else -signf(gap)
		main.host.film_in = [i, k]
		if t == throw_at:   # the second player is sent away at the most a throw goes
			var f = S.fighters[1]
			f.state = "launched"
			f.launchT = 1.0
			f.vx = hard
			f.vy = 0.4 * hard
		if t >= gone:
			for f in S.fighters:
				f.out = f.out or SimMeet.isPack(f)
		if late:
			PaneWorld._sent = 0.0
		main.frame(1.0 / 60.0)
		var v: float = _share(P._terrain_mat)
		out.share.append(v / most)
		out.fast.append(pw.town_run.y)
		if throw_at >= 0:
			out.low.append(_low_tones(P._cover_mat))
		out.seen.append(1.0 if pw._pack_seen(S, pw.view_cam_x, Vector2(1280.0, 720.0)) else 0.0)
		var d = P._terrain_mat.get_shader_parameter("calm_pace_dug")
		out.dug.append(0.0 if d == null else float(d) / RenderLook.RUN_CALM_FAST)
		out.run.append(pw.pace_run)   # without the opening sweep's, which is a fast view's
		out.pace.append(absf(SimWrap.sdx(at, pw.view_cam_x)) * 360.0 / (tan(deg_to_rad(pw.cam_rig.fov) * 0.5) * pw.cam_rig.position.z))
		at = pw.view_cam_x
		out.off = maxf(out.off, absf(out.dug[-1] - smoothstep(0.0, 1.0, maxf(pw.town_run.y, PaneWorld._sent))) if RenderSeeThrough.run else 0.0)
		var own: float = RenderLook.RUN_CALM * smoothstep(0.0, 1.0, pw.pace_run)   # the Pile-On's part of it: it comes during the opening sweep, whose own calm is a fast view's (town_calm_check)
		out.up = maxf(out.up, own - last)
		out.down = maxf(out.down, last - own)
		last = own
		out.sent = maxf(out.sent, absf(v - maxf(own, RenderLook.RUN_CALM_FAST * smoothstep(0.0, 1.0, maxf(pw.town_run.y, PaneWorld._sent) if RenderSeeThrough.run else 0.0))))
		out.apart = maxf(out.apart, maxf(absf(_share(P._cover_mat) - v), absf(_share(pw._tiles.mat) - v) if pw._tiles != null else 0.0))
		for m in [P._tree_mat, P._bld_mat, P._front_mat, P._town_mat, pw._sky_mat]:
			out.stray += int(_share(m) > 0.0)
	out.sum = "%d" % S.tick
	for f in S.fighters:
		out.sum += "|%.9f,%.9f,%.6f" % [f.x, f.y, f.hp]
	return out


## The tones cover.gdshaderinc gives a dark, a middling and a pale plant or rock low on the ground, in relative luminance before the world's light: its calm_town, then its calm_pace. OWN: how much brighter a ground's own middle
## tone is than what it is drawn at, as in the desert.
func _low_tones(m: ShaderMaterial) -> Array:
	const OWN: float = 2.0
	var town = m.get_shader_parameter("calm_town")
	var low = m.get_shader_parameter("calm_pace_low")
	var by: Vector3 = Vector3.ZERO if town == null else town
	var own: float = OWN * (0.2 if low == null else low.y)
	var aim: float = own if low == null or high else lerpf(own, low.y, low.x)
	var out: Array = []
	for l in [0.09, 0.2, 0.3]:
		var d: float = maxf(l - by.z, 0.0)
		var c: float = lerpf(l, l - d + d / (1.0 + d / RenderLook.CALM_COVER), by.y)
		out.append(lerpf(c, lerpf(aim, by.z * (1.0 if low == null else low.z), by.y), _share(m)))
	return out


## The first tick from `from` on at which a list is over a value; 100000: never.
static func _first(list: Array, over: float, from: int = 0) -> int:
	for t in range(from, list.size()):
		if list[t] > over:
			return t
	return 100000


static func _most(list: Array, from: int = 0, to: int = 100000) -> float:
	var m: float = 0.0
	for t in range(from, mini(to, list.size())):
		m = maxf(m, list[t])
	return m


static func _least(list: Array, from: int, to: int) -> float:
	var m: float = 9.0
	for t in range(from, mini(to, list.size())):
		m = minf(m, list[t])
	return m


func _run() -> void:
	await process_frame
	if late or high:
		_throws()
		_end()
		return
	const BEGIN: int = 460   # the players have met, and the opening sweep and its calm are over
	# a smoothstep over n seconds rises by at most 1.5 / n a second
	var up: float = 1.5 / 60.0 / RenderLook.RUN_CALM_IN_S * RenderLook.RUN_CALM * (1.0 if not snap else 0.1)
	var down: float = 1.5 / 60.0 / RenderLook.RUN_CALM_OUT_S * RenderLook.RUN_CALM * (1.0 if not snap else 0.1)
	const GONE: int = 900
	var one: Dictionary = _play(1300, func(t: int) -> bool: return t >= BEGIN and t < BEGIN + 300, true, true, true, true, -1, 1700.0, GONE)
	var runs: int = _first(one.pace, 7.0, BEGIN)
	_say(runs < BEGIN + 200, "the player's run takes the view along: it is at a running pace from tick %d, at most %.1f pixels a tick" % [runs, _most(one.pace, BEGIN, BEGIN + 300)])
	var body: int = _first(one.seen, 0.5)
	var from: int = _first(one.run, 0.0)
	var all: int = _first(one.run, 0.999, from)
	_say(body < BEGIN and from >= body and from <= body + 2 and all <= from + int(60.0 * RenderLook.RUN_CALM_IN_S) + 1, "there is none before a pack body is in the picture (tick %d); it begins at tick %d and all of it is there at tick %d" % [body, from, all])
	_say(one.up <= up * 1.02 and one.down <= down * 1.02 and one.up > 0.0 and one.sent <= 0.0001, "the most it rises in a frame is %.4f and the most it falls %.4f of the way to the middle tone" % [one.up, one.down])
	if snap:
		_end()
		return
	_say(_least(one.share, BEGIN, BEGIN + 300) > 0.999, "all of it is there before the run and through it (%.3f at least)" % _least(one.share, BEGIN, BEGIN + 300))
	var left: int = 0   # the last tick a pack body was in the picture
	for t in range(one.seen.size()):
		if one.seen[t] > 0.5:
			left = t
	var stays: int = left + int(60.0 * RenderLook.RUN_CALM_HOLD_S)
	_say(left < GONE + 60 and _least(one.share, BEGIN, stays - 2) > 0.999 and one.share[mini(stays + 20, 1299)] < 0.999, "it stays %.1f seconds after the last one has left the picture (tick %d), and then it goes" % [RenderLook.RUN_CALM_HOLD_S, left])
	_say(one.share[-1] <= 0.0 and _most(one.share) > 0.0, "and is gone at the end (%.3f)" % one.share[-1])
	_say(one.apart <= 0.0 and one.stray == 0, "the ground, its cover and the tile ground are given the same; the trees, the houses and the sky none (%.3f, %d)" % [one.apart, one.stray])
	var stop: Dictionary = _play(1120, func(t: int) -> bool: return t >= BEGIN and t < BEGIN + 600 and (t - BEGIN) % 120 < 60, true, true, true)
	_say(_least(stop.share, BEGIN, 1120) > 0.999, "in stop-and-go it stays as it is (%.3f at least)" % _least(stop.share, BEGIN, 1120))
	for row in [["one on one but what a fast view has", false, true, true, true], ["with Reduce flashing off", true, true, false, true], ["with the switch off", true, false, true, true], ["without calm_town", true, true, true, false]]:
		var no: Dictionary = _play(800, func(t: int) -> bool: return t >= BEGIN, row[1], row[2], row[3], row[4])
		var own: float = 0.0
		for t in range(no.share.size()):   # but for what a fast view has of itself (the opening sweep)
			own = maxf(own, no.share[t] - (no.dug[t] if row[2] else 0.0))
		_say(own <= 0.0001 and no.stray == 0, "none %s (%.3f)" % [row[0], own])
	_say(_most(one.dug, BEGIN) <= 0.0, "a Pile-On leaves dug earth as it is (%.3f)" % _most(one.dug, BEGIN))
	_throws()
	var was: Dictionary = _play(1300, func(t: int) -> bool: return t >= BEGIN and t < BEGIN + 300, true, false, true, true, -1, 1700.0, GONE)
	_say(was.sum == one.sum, "the sim is the same with the switch on and off, after 1300 ticks")
	_end()


## Row 6.
func _throws() -> void:
	const SENT: int = 420
	var sent: Dictionary = _play(1080, func(_t: int) -> bool: return false, false, true, true, true, SENT, 3000.0)
	var by: int = SENT + int(ceilf(60.0 * RenderLook.RUN_CALM_THROW_S)) + 2
	_say(sent.share[SENT - 1] <= 0.0 and minf(sent.share[by], sent.dug[by]) > 0.999, "a hard throw brings it one on one: none before the blow (%.2f), all of it %d ticks on (%.2f), on dug earth too (%.2f)" % [sent.share[SENT - 1], by - SENT, sent.share[by], sent.dug[by]])
	if late:
		return
	var back: float = 0.0   # the most one of them comes back from its highest or its lowest, from the blow until all of the view's calm is there
	var quick: float = _most(sent.fast, SENT)
	var there: int = _first(sent.fast, quick - 0.001, SENT)
	for k in range(3):
		var was: float = sent.low[SENT][k]
		var top: float = was
		var foot: float = was
		for t in range(SENT, mini(there + 1, sent.low.size())):
			var l: float = sent.low[t][k]
			top = maxf(top, l)
			foot = minf(foot, l)
			back = maxf(back, maxf(top - l if top - was > 0.01 else 0.0, l - foot if was - foot > 0.01 else 0.0))
	_say(quick > 0.7 and back <= 0.01, "the plants and the rocks go one way: none comes back by more than %.3f in luminance (%.2f of the view's calm is there at tick %d)" % [back, quick, there])
	if high:
		return
	var step: float = 0.0
	var least: float = 1.0
	for t in range(SENT + 1, sent.share.size()):
		step = maxf(step, sent.share[t] - sent.share[t - 1])
		if t > by and sent.fast[t] > 0.5:
			least = minf(least, sent.share[t])
	_say(step <= 1.5 / 60.0 / RenderLook.RUN_CALM_THROW_S * 1.02 and least > 0.9 and sent.off <= 0.0001, "it comes by %.3f of itself a tick at most, and no less than nine tenths of it is there while the view is fast (%.2f)" % [step, least])
	_say(sent.share[-1] <= 0.0 and sent.dug[-1] <= 0.0, "and it goes again (%.3f, %.3f)" % [sent.share[-1], sent.dug[-1]])
	var soft: Dictionary = _play(600, func(_t: int) -> bool: return false, false, true, true, true, SENT, 900.0)
	_say(_most(soft.share, SENT) <= smoothstep(0.0, 1.0, _most(soft.fast, SENT)) + 0.0001, "a lighter throw brings none of its own (%.3f)" % _most(soft.share, SENT))


func _end() -> void:
	print("run calm check %s" % ("passed" if bad == 0 else "FAILED"))
	quit(0 if bad == 0 else 1)
