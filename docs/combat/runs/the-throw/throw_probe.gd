extends SceneTree
## Which send a full hold of the right stick really gives, and the skid it makes (docs/combat/the-throw.md sections 2, 3 and 6). Combat's own
## reading; QA's rows are docs/qa/throw-acceptance.md. NOT in CI. Copy it into a scratch tree's sim/director/tools and run it there:
##   godot --headless --path <tree> --script res://sim/director/tools/zz_throw_probe.gd [-- --tries=10 --dirs=toward,down --tiers=1,2,3,4 --deg=10 --dry]
## The press is a press: the stick is held through the input until his top stage, then let go, beside a rival standing on the ground who does
## nothing. Ten open spots, both facings. Every throw prints its own line; the counts come after. A hold that sent nobody is counted as such.
## Where the length goes: from the speed he touches with, the same braking is run on level ground, then along the real ground as it lay before
## the throw without ever leaving it. Level less that is the slope's share; that less the real skid is the bumps' (leaving the ground, landing
## again) and his own trench's. --dry digs no trench, so the two runs together split those last two.

const BH: float = 75.0
var dry: bool = false


func _arg(name_: String, d: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + name_ + "="):
			return a.substr(name_.length() + 3)
	return d


func _mk(seed_: int) -> SimState:
	var S: SimState = SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	return S


## Open spots: no building within 45 bh ahead or 4 behind, no water, never over --deg degrees read over 256 units in the first 45 bh (10 is Game Design's start).
func _spots(S: SimState, want: int) -> Array:
	var out: Array = []
	var no := {"building": 0, "sea": 0, "water": 0, "slope": 0}
	var steep: float = tan(deg_to_rad(float(_arg("deg", "10")))) * 256.0
	for i in range(int(SimConst.W / 80.0)):
		if out.size() >= want:
			break
		var x: float = SimWrap.wrap(float(i) * 80.0)
		var d: float = 1.0 if out.size() % 2 == 0 else -1.0
		if not WorldStructures.along(S, SimWrap.wrap(minf(x - d * 300.0, x + d * 3500.0)), SimWrap.wrap(maxf(x - d * 300.0, x + d * 3500.0)), 10.0).is_empty():
			no.building += 1
			continue
		var ok := true
		for k in range(-4, 108):
			var xk: float = SimWrap.wrap(x + d * 32.0 * float(k))
			var g: float = WorldTerrain.groundY(S, xk)
			var g4: float = WorldTerrain.groundY(S, SimWrap.wrap(xk - d * 256.0))
			var why: String = "sea" if WorldTerrain.seaAt(S, xk) else ("water" if WorldWater.surfaceAt(S, xk) > g + 1.0 else ("slope" if absf(g - g4) > steep else ""))   # lakes and rivers too: a body skims off them, and that reads as a bounce
			if why != "":
				no[why] += 1
				ok = false
				break
		if ok and (out.is_empty() or absf(SimWrap.sdx(float(out[out.size() - 1][0]), x)) > 1500.0):
			out.append([x, d])
	print("spots looked at: %d, turned down for %s" % [int(SimConst.W / 80.0), str(no)])
	return out


func _word(dir: int, start: bool, release: bool, held: bool, lvl: int) -> SimIntent:
	var i := SimIntent.new()
	i.rsStart = start
	i.rsRelease = release
	i.rsHeld = held
	i.rsDir = dir
	i.rsLevel = lvl
	return i


## The skid the braking alone gives, bh: WorldContact.stepContact's rule from speed v, on level ground or along the ground h (heights every
## 8 units from the release, br the grip there), never leaving it.
func _model(v: float, tv: float, h: PackedFloat64Array, br: PackedFloat64Array, from: float, level: bool) -> float:
	var x: float = from
	var top: float = v * WorldContact.K_GAINCAP
	var roll: int = 0
	for _t in range(900):
		var i: int = clampi(int(x / SimConst.COL), 0, h.size() - 3)
		var u: float = x / SimConst.COL - float(i)
		var sl: float = 0.0 if level else (lerpf(h[i + 1], h[i + 2], u) - lerpf(h[i], h[i + 1], u)) / SimConst.COL
		var a: float = WorldSlide.MU * br[i] + WorldSlide.KV * v + WorldSlide.GRAV * sl
		if v < WorldContact.K_SK2TU or roll > 0:
			a *= WorldContact.K_TUMBRAKE
			roll += 1
		var v2: float = maxf(0.0, v - a * SimConst.DT)
		if top > 0.0:
			v2 = minf(v2, top)
		x += (v + v2) * 0.5 * tv * SimConst.DT
		v = v2
		if v <= WorldContact.K_STOP or roll >= WorldContact.K_TUMT:
			break
	return (x - from) / BH


func _throw(seed_: int, x: float, d: float, tier: int, what: String) -> Dictionary:
	var S := _mk(seed_)
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.ai = null
		f.ki = 100.0
		f.hp = 100000.0
	A.tier = tier
	A.power = 50.0
	A.x = x
	D.x = SimWrap.wrap(x + d * 58.0)
	A.y = WorldTerrain.groundY(S, A.x, A.z)
	D.y = WorldTerrain.groundY(S, D.x, D.z)
	var none := SimIntent.new()
	var r := {"sent": false, "plan": "none", "cue": "", "up": 0.0, "hold": 0, "stage": 0, "of": 0, "ang": 0.0, "force": 0.0, "bounces": 0, "len": 0.0, "slideT": 0, "air": 0, "how": "", "offT": 0, "lips": 0, "first": "-", "slope": 0.0, "cuts": [], "v0": 0.0, "level": 0.0, "shape": 0.0, "hops": [], "grip": 0.0}
	for _k in range(10):
		SimCore.step(S, [none, none]); S.out.fx.clear(); S.out.feed.clear()
	var dir: int = {"toward": SimStrikeRead.RIGHT if d > 0.0 else SimStrikeRead.LEFT, "down": SimStrikeRead.DOWN, "up": SimStrikeRead.UP}[what]
	var held: int = 0
	var let_go := false
	var atTop: int = 0
	var bad := 0
	for k in range(420):
		var w: SimIntent
		if let_go:
			w = none
		elif atTop >= 6 or held >= 300:
			w = _word(dir, false, true, false, int(DirStick._reader().level_at(held)))
			let_go = true
			r.hold = held
			r.stage = DirBeamMove.stage(A)
			r.of = DirBeamMove._g(A, DirBeamMove.M_COUNT)
			r.up = (D.y - WorldTerrain.groundY(S, D.x, D.z)) / BH
		else:
			w = _word(dir, held == 0, false, true, int(DirStick._reader().level_at(held)))
			held += 1
		A.ki = 100.0
		SimCore.step(S, [w, none])
		if not let_go and DirBeamMove._g(A, DirBeamMove.M_COUNT) > 0 and DirBeamMove.stage(A) >= DirBeamMove._g(A, DirBeamMove.M_COUNT):
			atTop += 1
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "stick_full_send":
				r.cue = String(e.source)
			if String(e.type) == "launch_plan" and int(e.target) == 1:
				r.plan = String(e.chosen)
		S.out.fx.clear(); S.out.feed.clear()
		if D.state == "launched":
			r.sent = true
			break
	if not r.sent:
		r.how = "never sent (%s)" % D.state
		SimCore.dispose(S)
		return r
	if dry:
		WorldContact.K_FUR[0] = 0.0   # no trench: its depth is held at nothing
		WorldContact.K_FUR[1] = 0.0
		WorldContact.K_FUR[2] = 0.0
	var h := PackedFloat64Array()
	var br := PackedFloat64Array()
	var x0: float = D.x
	var way: float = signf(D.vx) if D.vx != 0.0 else d
	for k in range(900):
		var xk: float = SimWrap.wrap(x0 + way * SimConst.COL * float(k))
		h.append(WorldTerrain.groundY(S, xk))
		br.append(WorldContact._brake(S, xk))
	var offX: float = 0.0
	var vb: float = 0.0
	var touched := false
	var n0: int = S.storeN
	var tx: float = 0.0
	var pvx: float = 0.0
	var pvy: float = 0.0
	for k in range(900):
		pvx = D.vx / maxf(0.001, D.launchT)
		pvy = D.vy
		var b0: float = D.bounces
		SimCore.step(S, [none, none]); S.out.fx.clear(); S.out.feed.clear()
		if D.state != "launched":
			break
		if r.first == "-" and (D.bounces > b0 or D.slide > 0.0):
			var gs: float = signf(pvx) * 64.0
			r.slope = rad_to_deg(atan((WorldTerrain.groundY(S, SimWrap.wrap(D.x + gs)) - WorldTerrain.groundY(S, SimWrap.wrap(D.x - gs))) / 128.0))
			r.first = "%s, force %.1f at %.0f deg to the ground" % ["bounces" if D.bounces > b0 else "skids", (pvx * pvx + pvy * pvy) / 810000.0, rad_to_deg(atan2(-pvy, absf(pvx))) + r.slope]
		if D.bounces > b0:
			r.bounces += 1
		r.lips = maxi(r.lips, int(D.jLips))
		if D.slide > 0.0:
			if not touched:
				touched = true
				tx = D.x
				var sl: float = (WorldTerrain.groundY(S, SimWrap.wrap(D.x + signf(pvx) * 64.0)) - WorldTerrain.groundY(S, D.x)) / 64.0
				r.ang = rad_to_deg(atan2(-pvy, absf(pvx))) + rad_to_deg(atan(sl))
				r.force = (pvx * pvx + pvy * pvy) / 810000.0
				r.v0 = absf(pvx)
				var s0: float = tan(deg_to_rad(r.slope)) * way
				var vN: float = absf(pvx + s0 * pvy) / sqrt(1.0 + s0 * s0) / sqrt(1.0 + s0 * s0)   # the contact's split: only the part along the ground goes on
				var at: float = maxf(0.0, SimWrap.sdx(x0, D.x) * way)
				r.level = _model(vN, D.launchT, h, br, at, true)
				r.shape = _model(vN, D.launchT, h, br, at, false)
				r.grip = br[clampi(int(at / SimConst.COL), 0, br.size() - 1)]
			elif offX != 0.0:
				r.hops.append([absf(SimWrap.sdx(offX, D.x)) / BH, vb, absf(D.vx) / maxf(0.001, D.launchT)])
			offX = 0.0
			vb = absf(D.vx) / maxf(0.001, D.launchT)
			r.slideT += 1
		elif touched:
			if offX == 0.0:
				offX = D.x
			r.offT += 1
		else:
			r.air += 1
	for k in range(n0, S.storeN):   # the trench's pieces in the order he cut them: [half width, depth], units
		var o: int = k * WorldStore.STRIDE
		if int(S.store[o]) == WorldStore.KIND_TRENCH and S.store[o + 8] > 20.0:   # a roll's furrow is 8 units: not the trench
			r.cuts.append([S.store[o + 8], S.store[o + 7]])
	r.how = String(D.state)
	r.len = absf(SimWrap.sdx(tx, D.x)) / BH if touched else 0.0
	SimCore.dispose(S)
	return r


## The trench's two ends against World's rule for the force he landed with (data/biomes/trench.json; soil and rock differ in width only, so
## the ground is taken from the cut that fits better). A trench that keeps one size all the way fails.
func _ends(r: Dictionary) -> String:
	if r.cuts.is_empty():
		return "INVALID, no trench"
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/trench.json")).body
	var F: float = r.force / float(b.refForce)
	var a: Array = r.cuts[0]
	var m: Array = a
	for c in r.cuts:
		if float(c[0]) < float(a[0]) * 0.75:
			m = c   # the first piece past the opening scoop
			break
	var z: Array = r.cuts[-1]
	var said: String = "opens %.1f x %.1f, then %.1f x %.1f, ends %.1f x %.1f, %d pieces" % [a[0] * 2.0 / BH, a[1] / BH, m[0] * 2.0 / BH, m[1] / BH, z[0] * 2.0 / BH, z[1] / BH, r.cuts.size()]
	var deep: float = float(b.depthBH) * pow(F, float(b.depthPow)) * BH
	var q0: float = r.v0 / (900.0 * sqrt(r.force))
	var q1: float = 600.0 / (900.0 * sqrt(r.force))   # he turns to a roll under 600
	var d0: float = deep * lerpf(float(b.slowDepth), 1.0, q0)
	var d1: float = deep * lerpf(float(b.slowDepth), 1.0, q1)
	var ok_: bool = absf(a[1] - d0) <= 0.15 * d0 and absf(z[1] - d1) <= 0.2 * d1 and float(z[0]) < 0.85 * float(m[0]) and float(a[0]) > 1.5 * float(m[0])
	return "%s: %s (depth should be %.1f to %.1f)" % ["PASS" if ok_ else "FAIL", said, d0 / BH, d1 / BH]


func _init() -> void:
	dry = "--dry" in OS.get_cmdline_user_args()
	if dry:
		print("DRY: no trench is dug")
	var trench: bool = FileAccess.file_exists("res://data/biomes/trench.json") and bool(JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/trench.json")).get("enabled", false))
	print("World's trench by force: %s" % ("on, both ends read" if trench else "off or not in this tree, ends not read"))
	var tries: int = int(_arg("tries", "10"))
	var S0 := _mk(7)
	var spots: Array = _spots(S0, tries)
	SimCore.dispose(S0)
	print("spots %d of %d: %s" % [spots.size(), tries, str(spots)])
	for what in _arg("dirs", "toward,down").split(","):
		for t in _arg("tiers", "1,2,3,4").split(","):
			var plans := {}
			var lens: Array = []
			var lev: Array = []
			var sha: Array = []
			for n in range(spots.size()):
				var r: Dictionary = _throw(7 + n, float(spots[n][0]), float(spots[n][1]), int(t), String(what))
				plans[r.plan] = int(plans.get(r.plan, 0)) + 1
				if r.sent:
					lens.append(r.len)
					if r.level > 0.0:
						lev.append(r.level)
						sha.append(r.shape)
				print("  %s T%s #%d x %.0f facing %+.0f | held %d, stage %d of %d, rival %.2f bh up | %s %s | first touch %s (slope %+.0f) | air %d, skid lands %.1f at %.0f deg, bounces %d, %.0f bh in %d ticks, off the ground %d, lips %d, ends %s" % [what, t, n, spots[n][0], spots[n][1], r.hold, r.stage, r.of, r.up, r.cue, r.plan, r.first, r.slope, r.air, r.force, r.ang, r.bounces, r.len, r.slideT, r.offT, r.lips, r.how])
				if r.level > 0.0:
					var hs: PackedStringArray = []
					for q in r.hops:
						hs.append("%.1f bh, %.0f to %.0f" % q)
					print("      length: level %.1f, along this ground %.1f, real %.1f | the slope takes %.1f, the rest %.1f | grip %.2f | off the ground: %s" % [r.level, r.shape, r.len, r.level - r.shape, r.shape - r.len, r.grip, "; ".join(hs) if not hs.is_empty() else "never"])
				if trench and r.sent:
					print("      ends " + _ends(r))
			lens.sort()
			print("SUM %s tier %s: %s; skid median %s bh (%s to %s)" % [what, t, str(plans), ("%.0f" % lens[lens.size() / 2]) if not lens.is_empty() else "-", ("%.0f" % lens[0]) if not lens.is_empty() else "-", ("%.0f" % lens[-1]) if not lens.is_empty() else "-"])
			lev.sort()
			sha.sort()
			if not lev.is_empty():
				print("    of the %d that skidded, middles: level %.1f, along this ground %.1f" % [lev.size(), lev[lev.size() / 2], sha[sha.size() / 2]])
	print("THROW PROBE: done, %d spots" % spots.size())
	quit(0)
