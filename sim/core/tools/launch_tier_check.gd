extends SceneTree
## The launch's tier for settle's bounce cap (Simulation, window 8; Game Design, docs/design/rulings-2026-12-06.md, the bounce cap's tier):
## a body sent while its sender is at tier 2, the sender raised to tier 3 on the journey's first tick, takes no ground bounce (tier 2's cap:
## settle's 0 under the energy model's one), and its stamp reads 2 until the journey ends, then 0. The same sends at tier 3 from the launch
## bounce (the row can see a bounce).
##   godot --headless --path . --script res://sim/core/tools/launch_tier_check.gd [-- --negative-control]
## --negative-control: the stamp cleared every tick, so the cap reads the sender's live tier 3; the tier-up sends must bounce.

var fails: int = 0
var neg: bool = false


func ok(c: bool, what: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


## Eight sends at 3,600 a second, 0.30 to 0.72 radians below level, from 400 above the ground on planet 7, each a new match (at tier 3 each
## meets the ground with a bounce: a steeper send lands, a shallower one skids).
## Returns [ground bounces in all, the stamp seen during flight (min, max), the stamp after the journey].
func _sends(tier0: float, tierUp: float) -> Array:
	var total: int = 0
	var smin: float = INF
	var smax: float = -INF
	var after: float = 0.0
	for k in range(8):
		var S := SimCore.createSim()
		SimCore.newMatch(S, 31 + k, {"p1": false, "p2": false}, {"intro": false, "planet": 7, "touch": 2, "planetGen": 3, "horde": false})
		for i in range(30):
			SimCore.step(S)
		var A = S.fighters[0]
		var D = S.fighters[1]
		A.tier = tier0
		var ang: float = 0.30 + 0.06 * float(k)
		D.x = SimWrap.wrap(A.x + 600.0)
		D.y = WorldTerrain.groundY(S, D.x) + 400.0
		SimDir.doLaunch(S, A, D, {"ux": SimDetMath.cos(ang), "uy": -SimDetMath.sin(ang)}, 1000.0)
		D.vx = 3600.0 * SimDetMath.cos(ang)
		D.vy = -3600.0 * SimDetMath.sin(ang)
		S.out.fx.clear()
		for t in range(600):
			if t == 1:
				A.tier = tierUp   # the sender tiers up in flight
			if neg:
				D.launchTier = 0.0
			SimCore.step(S, [SimIntent.new(), SimIntent.new()])
			for e in S.out.fx:
				if e.type == "bounce" and int(e.actor) == 1:
					total += 1
			S.out.fx.clear()
			S.out.feed.clear()
			if D.launchBy != null:
				smin = minf(smin, D.launchTier)
				smax = maxf(smax, D.launchTier)
			elif t > 2:
				SimCore.step(S, [SimIntent.new(), SimIntent.new()])   # the next step clears the stamp of a body with no sender
				after = D.launchTier
				break
		SimCore.dispose(S)
	return [total, smin, smax, after]


func _init() -> void:
	neg = OS.get_cmdline_user_args().has("--negative-control")
	var up: Array = _sends(2.0, 3.0)
	if neg:
		ok(int(up[0]) > 0, "NEGATIVE CONTROL: with the stamp cleared the cap reads the live tier 3, and the tier-up sends bounce (%d)" % int(up[0]))
	else:
		ok(int(up[0]) == 0, "sent at tier 2, the sender at tier 3 in flight: no ground bounce in eight sends (%d)" % int(up[0]))
		ok(float(up[1]) == 2.0 and float(up[2]) == 2.0, "the stamp is the launch's tier through the journey (%.1f to %.1f)" % [float(up[1]), float(up[2])])
		ok(float(up[3]) == 0.0, "the stamp is cleared once the journey is over (%.1f)" % float(up[3]))
		var three: Array = _sends(3.0, 3.0)
		ok(int(three[0]) > 0, "the same eight sends at tier 3 from the launch bounce (%d): the row can see a bounce" % int(three[0]))
	print("LAUNCH TIER: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)
