extends SceneTree
## The shell scan, old against new, on the Pile-On planet (Performance and Platform, 2026-12-10). In a scratch tree with the patch applied and the old render/vfx/stages.gd
## copied to res://stages_old.gd without its class_name line (checks.mjs does both). Buildings near and far are gutted before the first tick and more during the run;
## both scans are stepped on the same state. Every scan tick their puffs (building -> next tick) and counters must match, except a building gutted since its share was
## last looked at, which the new scan may take one scan later. Also times the two.
##   godot --headless --path . --script res://shell_same.gd

const Old = preload("res://stages_old.gd")


func _init() -> void:
	var su: Dictionary = load("res://net/lan.gd").SETUP.duplicate(true)
	su["horde"] = true
	var S := SimCore.createSim()
	SimCore.newMatch(S, 77, {"p1": false, "p2": false}, su)
	var a = Old.new()
	var b := VfxStages.new()
	a.reset()
	b.reset()
	var da := VfxDebris.new()
	var db := VfxDebris.new()
	da.reset(4)
	db.reset(4)
	da.quality = VfxLook.Q_HIGH
	db.quality = VfxLook.Q_HIGH
	var x: float = S.fighters[0].x
	var near: Array = []
	for i in range(S.buildings.size()):
		if absf(SimWrap.sdx(x, S.buildings[i].x)) < VfxStages.p("plume_reach"):
			near.append(i)
	for k in range(0, near.size(), 3):
		S.buildings[near[k]].hp = S.buildings[near[k]].maxhp * 0.05
	for i in range(0, S.buildings.size(), 11):
		S.buildings[i].hp = S.buildings[i].maxhp * 0.05
	print("buildings %d, within reach of the fighter %d" % [S.buildings.size(), near.size()])
	var ta: int = 0
	var tb: int = 0
	var worstA: int = 0
	var worstB: int = 0
	var scans: int = 0
	var differ: int = 0
	var late: int = 0
	var every: int = int(VfxStages.p("scan_every"))
	for t in range(1, 601):
		if t == 305:   # more gutted between two scans: the new scan may be one scan late with these
			for k in range(1, near.size(), 3):
				S.buildings[near[k]].hp = S.buildings[near[k]].maxhp * 0.05
		var u0: int = Time.get_ticks_usec()
		a.step(S, false, da, Callable(), 2, false)
		var u1: int = Time.get_ticks_usec()
		b.step(S, false, db, Callable(), 2, false)
		var u2: int = Time.get_ticks_usec()
		ta += u1 - u0
		tb += u2 - u1
		worstA = maxi(worstA, u1 - u0)
		worstB = maxi(worstB, u2 - u1)
		if t % every == 0:
			scans += 1
			var same: bool = a._next_puff.hash() == b._next_puff.hash() and int(a.made.get("plume", 0)) == int(b.made.get("plume", 0))
			if not same:
				if t >= 305 and t < 305 + 90:   # the plumes' own beat (plume_every 30) keeps a late start's offset for a few scans
					late += 1
				else:
					differ += 1
	print("scan ticks %d, puffs old %d new %d, differing scan ticks %d (plus %d just after buildings were gutted mid-run)" % [scans, int(a.made.get("plume", 0)), int(b.made.get("plume", 0)), differ, late])
	print("step time, 600 ticks (indicative): old mean %.3f worst %.3f ms; new mean %.3f worst %.3f ms" % [ta / 600000.0, worstA / 1000.0, tb / 600000.0, worstB / 1000.0])
	quit(0)
