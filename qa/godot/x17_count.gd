extends SceneTree
## X-17: beams that started by any input other than the right stick or RT + B (sprint A1, A-COMBAT-08; the aim is 0, and it must pass from A2). Replays black box files on the tree each was built from and counts, for slot 0 (the human), what started each beam.
## A beam start is the exchange beam's `beam_charge` start or the beam trial's `beam_fire` "space" (Orb's trial build). The source rule is Encounter's, shared with sim/director/tools/ai_inputs_check.gd, which reads the computer's side of X-17:
##   stick  a `beam_stage` cue within 5 ticks before (QA found the charge can follow the stage cue by 3 ticks), or RB's right stick let go (rsRelease on the RB layer) within the stick beam's maxWaitTicks (90) before; more than 5 ticks after the release is also listed as "late"
##   rtb    RT held (stance mask bit 4), no stick beam: RT + B
##   other  anything else: B alone, B with the dodge or a stance held, a face-button combination, a stale queued signature
## Each `other` is listed with its tick and slot 0's last 12 ticks of buttons, so it can be read.
##   bash tools/godot-run.sh --path <tree> --script res://qa/godot/x17_count.gd -- <file.json> [<file.json> ...]
## Lines: X17 <file> stick N (late N), rtb N, other N (beams: N charge, N space), then OTHER and LATE lines; the last line is X17 TOTAL. Read-only.

func _init() -> void:
	SimInputData.load_and_apply()
	var tot := {"stick": 0, "late": 0, "rtb": 0, "other": 0, "charge": 0, "space": 0}
	for path in OS.get_cmdline_user_args():
		var c: Dictionary = _count(path)
		for k in tot:
			tot[k] += int(c[k])
		print("X17 %s stick %d (late %d), rtb %d, other %d (beams: %d charge, %d space), ticks %d" % [path.get_file(), c.stick, c.late, c.rtb, c.other, c.charge, c.space, c.ticks])
		for o in c.others:
			print("OTHER %s %s" % [path.get_file(), o])
		for o in c.lates:
			print("LATE %s %s" % [path.get_file(), o])
	print("X17 TOTAL stick %d (late %d), rtb %d, other %d (beams: %d charge, %d space)" % [tot.stick, tot.late, tot.rtb, tot.other, tot.charge, tot.space])
	quit()


## The source of a beam started at tick t: slot 0's last beam_stage cue, last RB-layer release and stance mask then.
static func source(t: int, stage: int, rel: int, mask: int, wait: int) -> String:
	if t - stage <= 5:
		return "stick"
	if t - rel <= wait:
		return "stick" if t - rel <= 5 else "late"
	if (mask & 4) != 0:
		return "rtb"
	return "other"


func _count(path: String) -> Dictionary:
	var rp = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text())
	if rp.has("replay"):
		rp = rp.replay
	var packed: Array = []
	for inp in rp.inputs:
		var it = null
		var p: int = SimReplay.join(inp[2], inp[3])
		if p != -1:
			it = SimIntent.unpack(p)
			if inp.size() == 5 and it != null:
				SimIntent.unpack2(int(inp[4]), it)
		packed.append(it)
	var S := SimCore.createSim()
	SimCore.newMatch(S, int(rp.seed), rp.ai, rp.get("setup", {}))
	var cur: Array = []
	cur.resize(SimStage.slotCount(S))
	var ii: int = 0
	var ti: int = 0
	var stageT: int = -100
	var relT: int = -100000
	var wait: int = int(DirBeamMove.cfg().get("maxWaitTicks", 90))
	var hist: Array = []
	var res := {"stick": 0, "late": 0, "rtb": 0, "other": 0, "charge": 0, "space": 0, "others": [], "lates": [], "ticks": int(rp.ticks)}
	for t in range(int(rp.ticks)):
		while ti < rp.toggles.size() and int(rp.toggles[ti][0]) == t:
			SimCore.toggleAI(S, int(rp.toggles[ti][1]))
			ti += 1
		while ii < rp.inputs.size() and int(rp.inputs[ii][0]) == t:
			cur[int(rp.inputs[ii][1])] = packed[ii]
			ii += 1
		var itx = cur[0]
		var fl: Array = []
		if itx != null:
			for k in ["light", "heavy", "sig", "sigHeld", "dodge", "guard", "power", "powerPress", "context", "transform", "rsStart", "rsHeld", "rsRelease"]:
				if itx.get(k):
					fl.append(k)
			if int(itx.stanceMask) != 0:
				fl.append("mask%d" % int(itx.stanceMask))
		hist.append("%d:%s" % [t, "+".join(fl) if not fl.is_empty() else "-"])
		if hist.size() > 12:
			hist.pop_front()
		SimCore.step(S, cur)
		var read: SimIntent = S.fighters[0].input
		if read != null and read.rsRelease and (int(read.rsMask) & 2) != 0:
			relT = t
		for e in S.out.fx:
			if e.type != "cue" or int(e.actor) != 0:
				continue
			var k2: String = str(e.kind)
			if k2 == "beam_stage":
				stageT = t
				continue
			var kind: String = ""
			if k2 == "beam_charge" and str(e.text) == "start":
				kind = "charge"
			elif k2 == "beam_fire" and str(e.text) == "space":
				kind = "space"
			if kind == "":
				continue
			res[kind] += 1
			var src: String = source(t, stageT, relT, int(read.stanceMask) if read != null else 0, wait)
			if src == "stick" or src == "late":
				res.stick += 1
				if src == "late":
					res.late += 1
					res.lates.append("t=%d (%s) %d ticks after the release" % [t, kind, t - relT])
			elif src == "rtb":
				res.rtb += 1
			else:
				res.other += 1
				res.others.append("t=%d (%s) last 12 ticks: %s" % [t, kind, " ".join(hist)])
		S.out.fx.clear()
		S.out.feed.clear()
	SimCore.dispose(S)
	return res
