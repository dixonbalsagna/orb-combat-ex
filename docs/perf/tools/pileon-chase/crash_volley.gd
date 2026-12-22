class_name CrashVolley
extends RefCounted
## SCRATCH STAGE (Performance and Platform, 2026-12-21; hook-crash.mjs copies it into a scratch tree). It writes to the sim: a bench's staging, never part of a build.
##   --volley=<ticks>       every <ticks> from tick 600, send every live pack body into the standing buildings across the fighters' line nearest player one. Volleys take turns:
##                          all into one building (hits spread over a few ticks), then each into its own (all meet in the same tick: the worst case).
##   --volley-speed=<u/s>   2400 by default: through a house, and through a low tower.
##   --apart=<units>        every 600 ticks from tick 600, put player two that far along the line from player one, high up (a swing asked with the two far apart).

static var _read: bool = false
static var every: int = 0
static var speed: float = 2400.0
static var apart: float = 0.0
static var _last: int = -1
static var _volleys: int = 0
static var _across: Array = []   # [index, strength class] of every building whose footprint spans the line (read once, outside the measured volleys)


static func step(S: SimState) -> void:
	if not _read:
		_read = true
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--volley="):
				every = int(a.substr(9))
			elif a.begins_with("--volley-speed="):
				speed = float(a.substr(15))
			elif a.begins_with("--apart="):
				apart = float(a.substr(8))
	if every > 0 and _across.is_empty() and S.tick >= 300:
		for i in range(S.buildings.size()):   # every building, not the index: with the walls off the index leaves these out, and both arms must send into the same ones
			var b = S.buildings[i]
			if not WorldSettle.noTarget(b.landmark) and SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
				_across.append([i, clampi(WorldBrunt.strengthClass(b), 0, 2)])
	if S.tick < 600 or S.tick == _last:
		return
	_last = S.tick
	if apart > 0.0 and (S.tick - 600) % 600 == 0 and S.fighters.size() > 1 and not S.fighters[1].out:
		var a0 = S.fighters[0]
		var b1 = S.fighters[1]
		b1.x = SimWrap.wrap(a0.x + apart)
		b1.y = WorldTerrain.groundY(S, b1.x) + 3000.0
		b1.vx = 0.0
		b1.vy = 0.0
		print("crash_volley: tick %d, player two put %.0f along the line" % [S.tick, apart])
	if every > 0 and (S.tick - 600) % every == 0:
		_volley(S)


static func _volley(S: SimState) -> void:
	var a = S.fighters[0]
	var picks: Array = []   # [index, strength class, distance]
	var census: Array = [0, 0, 0]
	for reach in [6000.0, 12000.0, 40000.0]:   # near player one, so the meetings are on the screen
		for e in _across:
			var d: float = absf(SimWrap.sdx(a.x, S.buildings[e[0]].x))
			if d <= reach and S.buildings[e[0]].alive:
				picks.append([e[0], e[1], d])
				census[e[1]] += 1
		if not picks.is_empty():
			break
	if picks.is_empty():
		print("crash_volley: tick %d, no standing building across the line" % S.tick)
		return
	picks.sort_custom(func(p, q): return p[1] > q[1] if p[1] != q[1] else p[2] < q[2])
	var spread: bool = _volleys % 2 == 1
	_volleys += 1
	var sent: int = 0
	var tried: int = 0
	for f in S.fighters:
		if f.out or f.hd == null or f.hd.kind == 0:
			continue
		tried += 1
		var b = S.buildings[int(picks[(sent if spread else 0) % picks.size()][0])]
		SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz)
		f.x = SimWrap.wrap(b.x + SimBox.lo - (150.0 + (0.0 if spread else 40.0 * sent)))
		f.y = WorldStructures.baseY(S, b) + 40.0 + 20.0 * (sent % 4)
		f.z = 0.0
		if SimJuggle.send(S, f, speed, 150.0, 0.0, {"by": a}):
			sent += 1
	ChaseT.s["k_volley_n"] = sent
	print("crash_volley: tick %d, %s, %d of %d pack bodies sent; across the line: %d houses, %d low towers, %d tall; first pick %.0f away" % [S.tick, "one building each" if spread else "all at one", sent, tried, census[0], census[1], census[2], float(picks[0][2])])
