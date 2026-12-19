extends SceneTree
## Where the ground shader's street paint falls after the course turns, for docs/world/road-paint.md. Reads a match's lane table (S.lanes), turns the line as SimSwing does, and asks what is under the painted columns.
##   bash tools/godot-run.sh --fresh --path . --script res://docs/world/runs/road-paint/probe.gd -- <size> <seed> ...
## "R,size,seed,spans,painted_share,longest_run_units" then per turn "T,size,seed,deg,dry_points,no_building_1500,share,biomes of those".

const NEAR: float = 1500.0
const ZS: Array = [0.0, -1012.0, -2025.0]   # the three streets' middles, units


func _init() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var size: String = a[0]
	for si in range(1, a.size()):
		var seed_: int = int(a[si])
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, seed_, {"p1": false, "p2": false}, {"horde": false, "intro": false, "planet": seed_, "touch": 2, "planetGen": 3, "planetSize": size})
		var P: WorldPlanet.Planet = SimField._planet(S.frame.seed, S.frame.gen)
		var t: PackedFloat32Array = S.lanes
		var spans: Array = []
		var off: int = int(t[12])
		for k in range(int(t[3])):
			var x0: float = t[off + 6 * k]
			var x1: float = t[off + 6 * k + 1]
			if x1 > x0:
				spans.append([x0, x1])
		spans.sort_custom(func(p, q): return p[0] < q[0])
		var runs: Array = []
		for s in spans:
			if not runs.is_empty() and s[0] <= runs[-1][1] + 120.0:
				runs[-1][1] = maxf(runs[-1][1], s[1])
			else:
				runs.append([s[0], s[1]])
		var total: float = 0.0
		var longest: float = 0.0
		for r in runs:
			total += r[1] - r[0]
			longest = maxf(longest, r[1] - r[0])
		var circ: float = 2.0 * PI * SimField.R
		print("R,%s,%d,%d,%.3f,%.0f,%.0f" % [size, seed_, spans.size(), total / circ, longest, circ])
		var n: int = S.buildings.size()
		var turned: float = 0.0
		var pivot: float = S.fighters[0].x
		for deg in [0.0, 15.0, 45.0, 90.0, 180.0]:
			if deg != turned:
				SimSwing._applyTurn(S.frame, pivot, deg - turned)
				turned = deg
			var dry: int = 0
			var bare: int = 0
			var bios: Dictionary = {}
			for s in spans:
				var x: float = s[0] + 100.0
				while x < s[1] - 100.0:
					for z in ZS:
						SimField.placeIn(S.frame, SimWrap.wrap(x), z)
						var qx: float = SimField.ox
						var qy: float = SimField.oy
						var qz: float = SimField.oz
						if WorldField.heightBake(P, qx, qy, qz) < 0.0:
							continue
						dry += 1
						var lim: float = NEAR / SimField.R
						var found: bool = false
						for i in range(n):
							var dx: float = S.bDir[3 * i] - qx
							var dy: float = S.bDir[3 * i + 1] - qy
							var dz: float = S.bDir[3 * i + 2] - qz
							if dx * dx + dy * dy + dz * dz < lim * lim:
								found = true
								break
						if not found:
							bare += 1
							if z == 0.0:
								var b: String = WorldPlanetWorld.BIOME_NAME[SimField.biomeAt(S, SimWrap.wrap(x))]
								bios[b] = int(bios.get(b, 0)) + 1
					x += 200.0
			print("T,%s,%d,%.0f,%d,%d,%.2f,%s" % [size, seed_, deg, dry, bare, float(bare) / maxf(dry, 1), str(bios).replace(",", ";")])
	quit()
