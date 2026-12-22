class_name CraterStage
extends RefCounted
## SCRATCH STAGE (Performance and Platform, 2026-12-21; hook-ground.mjs copies it into a scratch tree). It writes to the sim: a bench's staging, never part of a build.
##   --crater=<radius,radius,...>   every --crater-every ticks from --crater-from, one crater of the next radius beside player one, sides taking turns: the dig, then the
##                                  blast on the buildings in 1.7 radii, then its debris, dust, ring and shake, as a landing does (sim/core/fighter.gd impact).
##                                  600 and under is dug as a body's impact, 6100 as the meteor, anything else as a power-up.
##   --crater-every=<ticks>  240 by default      --crater-from=<tick>  600 by default      --crater-dmg=<damage>  2000 by default

static var _read: bool = false
static var radii: PackedFloat64Array = PackedFloat64Array()
static var every: int = 240
static var from: int = 600
static var dmg: float = 2000.0
static var _n: int = 0
static var _last: int = -1


static func step(S: SimState) -> void:
	if not _read:
		_read = true
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--crater="):
				for r in a.substr(9).split(",", false):
					radii.append(float(r))
			elif a.begins_with("--crater-every="):
				every = int(a.substr(15))
			elif a.begins_with("--crater-from="):
				from = int(a.substr(14))
			elif a.begins_with("--crater-dmg="):
				dmg = float(a.substr(13))
	if radii.is_empty() or S.tick < from or S.tick == _last or (S.tick - from) % every != 0:
		return
	_last = S.tick
	var want: float = radii[_n % radii.size()]
	var by = S.fighters[0]
	var x: float = SimWrap.wrap(by.x + (1.0 if _n % 2 == 0 else -1.0) * (400.0 + 0.6 * want))
	_n += 1
	var meteor: bool = is_equal_approx(want, 6100.0)
	var E: float = (want / WorldCrater.R_BASE) * (want / WorldCrater.R_BASE)
	if meteor:
		E /= WorldCraters.meteorEMult()
	var kind: String = "impact" if want <= WorldCrater.ORD_R_MAX else "powerup"
	var rec = WorldCrater.dig(S, x, E, by, kind, 0.0, 1.0, false, 0.0, PackedFloat64Array(), meteor)
	var g: float = WorldTerrain.groundY(S, x)
	var down: int = WorldStructures.damageArea(S, x, g + 5.0, want * 1.7, dmg, by)
	SimFx.debris(S, x, g + 8.0, 12, "#6d6a66", 500.0, 0.0)
	SimFx.dust(S, x, g, 4, "", 0.0)
	SimFx.ring(S, x, g + 10.0, 1300.0, "#ffffff", 0.45, 10.0, 0.0)
	SimFx.shake(S, 30.0, x, 0.0)
	var got: float = 0.0 if rec == null else float(rec.r)
	ChaseT.s["k_crater_r"] = int(want)
	ChaseT.s["k_crater_got"] = int(got)
	ChaseT.s["k_crater_down"] = down
	print("crater_stage: tick %d, asked %d, dug %d%s, %d buildings fell" % [S.tick, int(want), int(got), " (refused)" if rec == null else "", down])
