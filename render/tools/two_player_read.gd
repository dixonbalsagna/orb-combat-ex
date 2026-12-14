extends SceneTree
## Two players in a Pile-On, the camera read by numbers: the camera as it ships, and beside it the same camera with a switch off, on the SAME matches, a tick at a time. A reading, not a check: it passes
## nothing. Where a fighter is comes from DrawnPlace (what the player sees), never from the camera's own sum; that sum stands beside it, so a camera that is out about where a body is drawn shows as that.
##   bash tools/godot-run.sh --headless --path . --script res://render/tools/two_player_read.gd -- [--scene=pileon2|pileon2apart|pileon2scatter] [--without=calm_two,calm_panes+calm_two] [--from=1 --to=9
##     --ticks=1920 --planet=7 --touch=3] [--each] [--dump=<file start>]
## In Orb's full state (node tools/orb-state.mjs <scratch copy>). The scenes are the flash clips' own (flash_capture.gd, the same seeds and pads), Reduce flashing on, 1280 by 720. --without: switches of SplitRig, one more
## camera a comma, + for several off at once. --each: every spell a player is off the picture. Read, for each camera:
##   off       a player is drawn in no picture: in one view, while the split opens or closes, and open; the longest spell in ticks; then the same by the camera's own sum
##   by height the split open: the share of ticks a player is drawn off the picture, by his height over the sea in body heights
##   out       the most the camera's sum misses a body that is drawn on the picture by, in pixels, and the nine-tenths value
##   size      the fighter's height, % of the whole picture's: the middle value, the smallest tenth, the smallest; one view, and a half
##   together  in one view with the two within 6 body heights: the share of ticks under 7%, and the longest run
##   covered   a player's chest is under the interface (his own column in a half; either's in one view). Read off captures at this size: if the interface moves, so must MAP, LEFT and RIGHT
##   still     the picture didn't move this tick (under a fifth of a pixel, the zoom under a twentieth of a percent): one view, and a half
##   jolts     the change of a picture's speed in a tick, screen widths a second, cuts aside: over 0.5, 1 and 2, and the sharpest; in one view, opening or closing, and open
const VW: float = 1280.0
const VH: float = 720.0
const BH: float = CamParams.BODY_H
const WHERE: Array = ["one view", "opening", "open"]
const BANDS: Array = [0, 40, 70, 100, 130, 170, 400]
const MAP: Vector3 = Vector3(123.0, 199.0, 70.0)                                                         # the planet map: its middle and its radius
const LEFT: Array = [Rect2(50, 32, 256, 68), Rect2(50, 390, 186, 27), Rect2(50, 425, 228, 145)]          # player one's plate, row of buttons and hints
const RIGHT: Array = [Rect2(976, 32, 252, 68), Rect2(833, 127, 396, 124), Rect2(1044, 392, 186, 27)]     # player two's

var seed: int = 0
var each: bool = false


func _rig(S: SimState, off: Array) -> SplitRig:
	var r := SplitRig.new()
	r.swing_view = CamPlaces.piece("swingView")
	r.peak_launch = CamPlaces.piece("peakLaunch")
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	for k in off:
		r.set(k, false)
	r.reset(S, VW, VH)
	return r


func _tally() -> Dictionary:
	var bands: Array = []
	for i in range(BANDS.size() - 1):
		bands.append([0, 0])
	return {"ticks": [0, 0, 0], "off": [0, 0, 0], "sum": [0, 0, 0], "run": 0, "longest": 0, "spells": [], "last": [null, null], "bands": bands, "out": [], "h1": [], "h2": [], "near": 0, "small": 0, "srun": 0, "slong": 0, "cov": [0, 0, 0],
		"still": [0, 0], "halves": 0, "opens": 0, "was": false, "j": [[0, 0, 0], [0, 0, 0], [0, 0, 0]], "sharp": [0.0, 0.0, 0.0], "where": ["", "", ""], "at": [null, null], "v": [Vector2.ZERO, Vector2.ZERO]}


static func _under(q: Vector2, boxes: Array, map: bool) -> bool:
	return (map and q.distance_to(Vector2(MAP.x, MAP.y)) < MAP.z) or boxes.any(func(b): return b.has_point(q))


func _read(S: SimState, fr: SplitFrame, r: Dictionary) -> void:
	var two: bool = fr.shows(0) and fr.shows(1)
	var w: int = 0 if not two else (2 if fr.sep >= 0.999 else 1)
	r.ticks[w] += 1
	r.opens += 1 if two and not r.was else 0
	r.was = two
	var gone: bool = false
	var under: bool = false
	for k in range(2):
		var f = S.fighters[k]
		if f.out:
			continue
		var on: bool = false      # drawn in a picture
		var sum: bool = false     # ... by the camera's own sum
		for p in range(2):
			if fr.shows(p):
				var d: Vector2 = DrawnPlace.at(fr, p, f.x, f.y, float(f.z), CamParams.CHEST)
				var c: Vector2 = fr.screen_pos(p, f.x, f.y + CamParams.CHEST, float(f.z))
				on = on or DrawnPlace.shown(fr, p, d)
				sum = sum or DrawnPlace.shown(fr, p, c)
				if DrawnPlace.shown(fr, p, d):
					r.out.append(d.distance_to(c))
					if w == 0:
						under = under or _under(d, LEFT + RIGHT, true)
					elif w == 2 and p == k:
						r.cov[1 + k] += 1 if _under(d, LEFT if k == 0 else RIGHT, k == 0) else 0
		if w == 2:
			for i in range(BANDS.size() - 1):
				if f.y / BH >= BANDS[i] and f.y / BH < BANDS[i + 1]:
					r.bands[i][0] += 1
					r.bands[i][1] += 0 if on else 1
		r.sum[w] += 0 if sum else 1
		if not on:
			r.off[w] += 1
			gone = true
			var last = r.last[k]   # his last spell, while it is this match's and under four ticks old
			if last != null and last[0] == seed and S.tick - last[3] <= 3:
				last[3] = S.tick
			else:
				r.last[k] = [seed, k, S.tick, S.tick, f.y / BH]
				r.spells.append(r.last[k])
	r.run = r.run + 1 if gone else 0
	r.longest = maxi(r.longest, r.run)
	if w == 0:
		var A = S.fighters[0]
		var B = S.fighters[1]
		var tall: float = 100.0 * BH * fr.cam_z[0] / VH
		var near: bool = not A.out and not B.out and maxf(absf(SimWrap.sdx(A.x, B.x)), absf(A.y - B.y)) <= 6.0 * BH
		r.h1.append(tall)
		r.cov[0] += 1 if under else 0
		r.near += 1 if near else 0
		r.small += 1 if near and tall < 7.0 else 0
		r.srun = r.srun + 1 if near and tall < 7.0 else 0
		r.slong = maxi(r.slong, r.srun)
	for p in range(2):
		if not fr.shows(p):
			r.at[p] = null
			continue
		var c := Vector3(fr.cam_x[p], fr.cam_y[p], fr.cam_z[p])
		if w == 2:
			r.h2.append(100.0 * BH * c.z / VH)
			r.halves += 1
		if r.at[p] == null or fr.cut:
			r.v[p] = Vector2.INF
		else:
			var o: Vector3 = r.at[p]
			var v := Vector2(SimWrap.sdx(o.x, c.x), c.y - o.y) * c.z / VW * 60.0
			if w != 1 and v.length() * VW / 60.0 < 0.2 and absf(c.z / o.z - 1.0) < 0.0005:
				r.still[0 if w == 0 else 1] += 1
			if r.v[p] != Vector2.INF:
				var d: float = (v - r.v[p]).length()
				for q in range(3):
					r.j[w][q] += 1 if d > [0.5, 1.0, 2.0][q] else 0
				if d > r.sharp[w]:
					r.sharp[w] = d
					r.where[w] = "seed %d t%d half %d" % [seed, S.tick, p + 1]
			r.v[p] = v
		r.at[p] = c


static func _three(a: Array) -> String:
	var h: Array = a.duplicate()
	h.sort()
	return "none" if h.is_empty() else "%.1f, %.1f, %.1f" % [h[h.size() / 2], h[h.size() / 10], h[0]]


func _print(name: String, r: Dictionary) -> void:
	var o: Array = r.out.duplicate()
	o.sort()
	print("%s: ticks %s, the split opens %d times" % [name, str(r.ticks), r.opens])
	print("   off %s, longest %d | by the camera's own sum %s" % [str(r.off), r.longest, str(r.sum)])
	var rows: PackedStringArray = []
	for i in range(r.bands.size()):
		if r.bands[i][0] > 0:
			rows.append("%d to %d: %.1f%% of %d" % [BANDS[i], BANDS[i + 1], 100.0 * r.bands[i][1] / r.bands[i][0], r.bands[i][0]])
	print("   by height, open: %s" % ("none" if rows.is_empty() else " | ".join(rows)))
	print("   out: the camera's sum misses a drawn body by %.0f px at most, nine tenths under %.0f" % [o[-1] if not o.is_empty() else 0.0, o[int(0.9 * (o.size() - 1))] if not o.is_empty() else 0.0])
	print("   size: one view %s; a half %s | together, under 7%%: %.1f%%, longest %d" % [_three(r.h1), _three(r.h2), 100.0 * r.small / maxf(1.0, r.near), r.slong])
	print("   covered: one view %.1f%%; player one in his half %.1f%%, player two %.1f%% | still: one view %.0f%%, a half %.0f%%" % [100.0 * r.cov[0] / maxf(1.0, r.ticks[0]), 100.0 * r.cov[1] / maxf(1.0, r.ticks[2]),
		100.0 * r.cov[2] / maxf(1.0, r.ticks[2]), 100.0 * r.still[0] / maxf(1.0, r.ticks[0]), 100.0 * r.still[1] / maxf(1.0, r.halves)])
	for w in range(3):
		print("   jolts, %-8s over 0.5, 1, 2: %s, sharpest %.2f %s" % [WHERE[w], str(r.j[w]), r.sharp[w], r.where[w]])
	if each:
		for g in r.spells:
			print("      off: seed %d P%d t%d to %d, %.0f body heights up" % [g[0], g[1] + 1, g[2], g[3], g[4]])


func _initialize() -> void:
	var o := {"from": 1, "to": 9, "ticks": 1920, "planet": 7, "touch": 3}
	var scene: String = "pileon2apart"
	var dump: String = ""
	var cams: Array = [["as it ships", []]]
	for a in OS.get_cmdline_user_args():
		each = each or a == "--each"
		if a.begins_with("--scene="):
			scene = a.substr(8)
		elif a.begins_with("--dump="):
			dump = a.substr(7)
		elif a.begins_with("--without="):
			for c in a.substr(10).split(","):
				cams.append(["without " + c, Array(c.split("+"))])
		for k in o:
			if a.begins_with("--%s=" % k):
				o[k] = int(a.split("=")[1])
	var probe := SplitRig.new()
	for c in cams:
		for k in c[1]:
			if not (probe.get(k) is bool):
				print("two_player_read FAILED: SplitRig has no switch called %s" % k)
				quit(1)
				return
	if not FlashCapture.PILEON.has(scene) or scene == "pileon1":
		print("two_player_read FAILED: no two-player scene called %s" % scene)
		quit(1)
		return
	var hook := FlashCapture.new(null)
	var state: String = hook._pileon_state()
	if state != "":
		print("two_player_read FAILED: %s" % state)
		quit(1)
		return
	var all: Array = cams.map(func(_c): return _tally())
	for sd in range(o.from, o.to):
		seed = sd
		var su: Dictionary = WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium"}, sd, true)
		su["planet"] = o.planet
		su["touch"] = o.touch
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": false}, RenderTileGround.setup_of(su))
		if not S.hordeOn:
			print("two_player_read FAILED: seed %d is no Pile-On" % sd)
			quit(1)
			return
		S.out.fx.clear()
		S.out.feed.clear()
		hook._pads = [FlashCapture.PadMix.new(0, sd * 31), FlashCapture.PadMix.new(1, sd * 31 + 7)]
		var rigs: Array = cams.map(func(c): return _rig(S, c[1]))
		for r in all:
			r.at = [null, null]
			r.was = false
			r.run = 0
			r.srun = 0
		var rows: PackedStringArray = []
		for t in range(o.ticks):
			SimCore.step(S, hook._pileon_in(S, scene, t) + [null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			var line: String = "%d" % S.tick
			for i in range(cams.size()):
				rigs[i].step(S, VW, VH, ev.duplicate())
				var fr: SplitFrame = rigs[i].current()
				_read(S, fr, all[i])
				line += " | %d %.3f %.1f %.1f %.4f %.1f %.1f %.4f" % [int(fr.shows(0)) + 2 * int(fr.shows(1)), fr.sep, fr.cam_x[0], fr.cam_y[0], fr.cam_z[0], fr.cam_x[1], fr.cam_y[1], fr.cam_z[1]]
			if dump != "":
				rows.append(line + " | %.0f %.0f %.0f %.0f" % [S.fighters[0].x, S.fighters[0].y, S.fighters[1].x, S.fighters[1].y])
			if S.horde.over != 0:
				break
		if dump != "":
			FileAccess.open("%s%d.txt" % [dump, sd], FileAccess.WRITE).store_string("\n".join(rows) + "\n")
	print("two players, %s, planet %d, seeds %d to %d, %d ticks each, a Pile-On in every one" % [scene, o.planet, o.from, o.to - 1, o.ticks])
	for i in range(cams.size()):
		_print(cams[i][0], all[i])
	quit(0)
