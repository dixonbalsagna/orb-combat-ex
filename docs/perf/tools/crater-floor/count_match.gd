extends SceneTree
## One AI-vs-AI match on a scratch tree hooked by hook-count.mjs: per tick, how many ground reads took a crater's level-floor block and how long that block took (Performance and Platform).
##   bash tools/godot-run.sh --path <tree> --script res://count_match.gd -- --planet=7 --seed=77 --ticks=10800 [--big=60] --out=<abs json>
## --big=T digs World's special crater (a radius of about 1,990) midway between the fighters at tick T, so a fight stands in a big flattened bowl; without it only the craters the match makes are read.
## JSON: {planet, seed, ticks, big, flatten, us:[tick us], calls:[], flat:[], fus:[], inbig:[fighters inside the big bowl], end}.

var planet: int = 7
var seed_: int = 77
var ticks: int = 10800
var big: int = 0
var outp: String = ""


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--planet="):
			planet = int(a.substr(9))
		elif a.begins_with("--seed="):
			seed_ = int(a.substr(7))
		elif a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--big="):
			big = int(a.substr(6))
		elif a.begins_with("--out="):
			outp = a.substr(6)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": true, "p2": true}, {"planet": planet, "touch": 1, "planetGen": 3, "intro": false})
	if SimField._F != null:
		WorldField.bakeStep(SimField._F, 1 << 40)
	var us: Array = []
	var calls: Array = []
	var flat: Array = []
	var fus: Array = []
	var inbig: Array = []
	var bx: float = NAN
	var br: float = 0.0
	for t in range(ticks):
		if big > 0 and t == big:
			bx = SimWrap.wrap(S.fighters[0].x + 0.5 * SimWrap.sdx(S.fighters[0].x, S.fighters[1].x))
			var made = WorldCrater.dig(S, bx, 17.2, S.fighters[0], "impact", 0.0, 1.0, true)
			br = float(made.r) if made != null and "r" in made else 1990.0
		var c0: int = WorldStore.pfCalls
		var f0: int = WorldStore.pfFlat
		var u0: int = WorldStore.pfUs
		var a: int = Time.get_ticks_usec()
		SimCore.step(S)
		us.append(Time.get_ticks_usec() - a)
		calls.append(WorldStore.pfCalls - c0)
		flat.append(WorldStore.pfFlat - f0)
		fus.append(WorldStore.pfUs - u0)
		var n: int = 0
		if not is_nan(bx):
			for fi in S.fighters:
				if absf(SimWrap.sdx(bx, fi.x)) < br:
					n += 1
		inbig.append(n)
		S.out.fx.clear()
		S.out.feed.clear()
		if SimCore.ended(S):
			break
	var end: String = "tick %d, store %d, x %.1f / %.1f, hp %.1f / %.1f" % [S.tick, int(S.storeN), S.fighters[0].x, S.fighters[1].x, S.fighters[0].hp, S.fighters[1].hp]
	var out := {"planet": planet, "seed": seed_, "ticks": us.size(), "big": big, "flatten": WorldCraters.globeFlatten(), "us": us, "calls": calls, "flat": flat, "fus": fus, "inbig": inbig, "bigR": br, "end": end}
	SimCore.dispose(S)
	var f := FileAccess.open(outp, FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	print("wrote ", outp, " | ", end)
	quit(0)
