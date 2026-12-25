extends SceneTree
## many-half (docs/camera/pending/many-half): in a split, each body the pictures leave out says which half's edge it is beyond.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/many_half_check.gd
## Two scripted players in a Pile-On, parting and coming back. In the split every entry of many_off is [slot, side, pane]: a half that is drawn, the
## one whose middle is nearer the body, and the side of that middle it is on. In one view it stays [slot, side].
const PC = preload("res://render/camera/tests/pile_calm_check.gd")
const VW := 1280.0
const VH := 720.0
var failed := 0


func ok(c: bool, what: String) -> void:
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _init() -> void:
	var n := {"split": 0, "bad": 0, "pane": 0, "side": 0, "near": 0, "one": 0, "one_bad": 0, "halves": [0, 0]}
	for seed in range(1, 4):
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": false, "p2": false}, WorldDefault.apply({"horde": true, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []]}, seed, true))
		S.out.fx.clear()
		var pads: Array = []
		for s in range(2):
			var p = PC.Pad.new()
			p.seat = s
			p.seed = seed * 31 + s
			pads.append(p)
		var st: Dictionary = {}
		var r := SplitRig.new()
		r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
		r.flat_mode = CamPlaces.flat_mode()
		r.flash_reduced = true
		r.pile_calm = true
		r.test_human_slot = -2
		r.many_above = false   # (its own check: many_above_check.gd)
		r.reset(S, VW, VH)
		for t in range(2400):
			SimCore.step(S, PC._roam(S, pads, st, t, seed))
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			r.step(S, VW, VH, ev)
			var fr: SplitFrame = r.current()
			for m in fr.many_off:
				if r.sep < 0.5:
					n.one += 1
					n.one_bad += int(m.size() != 2)
					continue
				n.split += 1
				if m.size() != 3 or not int(m[2]) in [0, 1]:
					n.bad += 1
					continue
				var k: int = int(m[2])
				n.halves[k] += 1
				n.pane += int(not bool(fr.active[k]))
				var d: float = SimWrap.sdx(fr.cam_x[k], S.fighters[int(m[0])].x)
				n.side += int(int(m[1]) != (1 if d >= 0.0 else -1))
				n.near += int(bool(fr.active[1 - k]) and absf(SimWrap.sdx(fr.cam_x[1 - k], S.fighters[int(m[0])].x)) < absf(d))
		SimCore.dispose(S)
	ok(n.split > 0 and n.bad == 0, "in a split every entry is [slot, side, pane] (%d entries, %d not)" % [n.split, n.bad])
	ok(n.halves[0] > 0 and n.halves[1] > 0, "both halves have some (%d and %d)" % [n.halves[0], n.halves[1]])
	ok(n.pane == 0 and n.near == 0, "the half is one that is drawn (%d not), and the nearer of the two (%d not)" % [n.pane, n.near])
	ok(n.side == 0 and n.halves[0] + n.halves[1] > 0, "the side is that half's own (%d not)" % n.side)
	ok(n.one > 0 and n.one_bad == 0, "in one view an entry stays [slot, side] (%d entries, %d not)" % [n.one, n.one_bad])
	print("many_half_check: %s" % ("5 checks passed" if failed == 0 else "%d of 5 FAILED" % failed))
	quit(1 if failed > 0 else 0)
