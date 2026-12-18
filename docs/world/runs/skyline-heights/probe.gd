extends SceneTree
## World's reading of the standing buildings and peaks of planets by size, for docs/world/skyline-heights.md. Reads only; nothing is written to the state.
##   bash tools/godot-run.sh --fresh --path . --script res://docs/world/runs/skyline-heights/probe.gd -- <size> <seed> ...
## Prints one CSV line per place ("P,size,seed,place,kind,count,top_h,top_shape,top_landmark,p90_h") and per peak ("K,size,seed,index,height_above_sea"), then one line per shape ("S,size,seed,shape,n,max_h,landmark").

func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var size: String = a[0]
	for si in range(1, a.size()):
		var seed_: int = int(a[si])
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, seed_, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": seed_, "touch": 2, "planetGen": 3, "planetSize": size})
		var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
		var per: Array = []
		per.resize(P.n)
		for i in range(P.n):
			per[i] = []
		var shapes: Dictionary = {}
		for b in S.buildings:
			var pl: int = b.place
			if pl < 0 or pl >= P.n:
				continue
			per[pl].append(b)
			var k: String = b.shape + "|" + str(b.landmark)
			if not shapes.has(k):
				shapes[k] = [0, 0.0]
			shapes[k][0] += 1
			shapes[k][1] = maxf(shapes[k][1], b.h)
		for i in range(P.n):
			var L: Array = per[i]
			if L.is_empty():
				print("P,%s,%d,%d,%d,0,0,,," % [size, seed_, i, P.kind[i]])
				continue
			var hs: Array = []
			var top: Variant = L[0]
			for b in L:
				hs.append(b.h)
				if b.h > top.h:
					top = b
			hs.sort()
			print("P,%s,%d,%d,%d,%d,%.0f,%s,%d,%.0f" % [size, seed_, i, P.kind[i], L.size(), top.h, top.shape, top.landmark, hs[int(0.9 * (hs.size() - 1))]])
		var pk: Array = WorldLandmarks.peaks(P)
		for j in range(pk.size()):
			print("K,%s,%d,%d,%.0f" % [size, seed_, j, pk[j].h])
		for k in shapes:
			print("S,%s,%d,%s,%d,%.0f" % [size, seed_, k, shapes[k][0], shapes[k][1]])
	quit()
