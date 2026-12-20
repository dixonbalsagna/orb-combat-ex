extends SceneTree
## The network seat (Camera, 2026-12-20; docs/camera/pending/net-seat), a reading, not a check: it passes nothing.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/net_seat_read.gd
## A two-seat Pile-On (the scatter clip's pads) and a duel pulled 60 body heights apart, with net_seat -1, 0, 1:
## ticks two panes show, ticks this PC's player is drawn off the picture.
const VW: float = 1280.0
const VH: float = 720.0

func _rig(S: SimState, seat: int) -> SplitRig:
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
	r.pile_calm = true
	r.net_seat = seat
	r.test_human_slot = seat if seat >= 0 else -2
	r.reset(S, VW, VH)
	return r

func _off(fr: SplitFrame, f) -> bool:
	for p in range(2):
		if fr.shows(p) and DrawnPlace.shown(fr, p, DrawnPlace.at(fr, p, f.x, f.y, float(f.z), CamParams.CHEST)):
			return false
	return true

func _initialize() -> void:
	var hook := FlashCapture.new(null)
	for scene in ["pileon", "duel"]:
		for sd in [3, 5]:
			var S := SimCore.createSim()
			if scene == "pileon":
				var su: Dictionary = WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium"}, sd, true)
				su["planet"] = 7
				su["touch"] = 3
				SimCore.newMatch(S, sd, {"p1": false, "p2": false}, RenderTileGround.setup_of(su))
				hook._pads = [FlashCapture.PadMix.new(0, sd * 31), FlashCapture.PadMix.new(1, sd * 31 + 7)]
			else:
				SimCore.newMatch(S, sd, {"p1": false, "p2": false}, WorldDefault.apply({}, sd, true))
			var rigs: Array = [_rig(S, -1), _rig(S, 0), _rig(S, 1)]
			var two: Array = [0, 0, 0]
			var off: Array = [0, 0, 0]
			var x0: float = float(S.fighters[0].x)
			var y0: float = float(S.fighters[0].y) + 10.0 * CamParams.BODY_H
			for t in range(1500):
				if scene == "pileon":
					SimCore.step(S, hook._pileon_in(S, "pileon2scatter", t) + [null, null, null])
				else:
					SimCore.step(S, [null, null])
					var g: float = smoothstep(200.0, 500.0, float(t)) - smoothstep(900.0, 1200.0, float(t))
					S.fighters[0].x = SimWrap.wrap(x0 - 30.0 * g * CamParams.BODY_H)
					S.fighters[1].x = SimWrap.wrap(x0 + (3.0 + 30.0 * g) * CamParams.BODY_H)
					S.fighters[0].y = y0
					S.fighters[1].y = y0 + 8.0 * g * CamParams.BODY_H
				var ev: Array = S.out.fx.duplicate()
				S.out.fx.clear()
				S.out.feed.clear()
				for i in range(3):
					rigs[i].step(S, VW, VH, ev.duplicate())
					var fr: SplitFrame = rigs[i].current()
					if fr.shows(0) and fr.shows(1) and fr.sep > 0.01:
						two[i] += 1
					var seat: int = [-1, 0, 1][i]
					for s in range(2):
						if (seat < 0 or s == seat) and not S.fighters[s].out and _off(fr, S.fighters[s]):
							off[i] += 1
				if scene == "pileon" and S.horde.over != 0:
					break
			print("%s seed %d: two panes shown, ticks (net_seat -1 / 0 / 1): %s; the player(s) framed off the picture: %s" % [scene, sd, str(two), str(off)])
	quit(0)
