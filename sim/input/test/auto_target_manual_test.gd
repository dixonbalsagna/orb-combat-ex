extends SceneTree
## Headless checks for the auto-target setting end to end (rulings-2026-12-19.md section 8.4; docs/controls/target-actions.md; Encounter's DirHorde.manual): the hub writes the player's setting
## (SimInputHub.set_auto_target, what UI's "auto_target" and "auto_target_p2" settings and both stick clicks set) as SimIntent.targetManual, a level in the second word that a predicted tick keeps;
## and in a Pile-On the same press that the game takes with auto-target on swings at the air with it off. Needs switches.targetClicks (the setting's whole feature) and the right stick. From the repo root:
##   godot --headless --path . --script res://sim/input/test/auto_target_manual_test.gd
## Exit 0 if every check passes.
const BH := 120.0
var fails: int = 0
var checks: int = 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print("ok    " if c else "FAIL  ", what)


func _init() -> void:
	SimInputData.load_and_apply()
	SimInputData.pin_switches_off()
	SimInputData.timing["switches"]["rightStick"] = true
	SimInputData.timing["switches"]["targetClicks"] = true
	SimInputData.clear_overrides()
	SimInputData.invalidate()
	var tc: Dictionary = DirInterrupt.data().get("target", {})
	var kept_was = tc.get("enabled", false)
	tc["enabled"] = true   # the kept target (Orb's state has it on; main's data does not)
	for auto_on in [true, false]:
		_run(auto_on, 1.0, "a body 1 body-height in front")
		_run(auto_on, 12.0, "an enemy 12 body-heights away")
	var hub := SimInputHub.new()
	hub.set_humans(true, true)
	hub.pad_button(0, "back", true)
	hub.pad_button(0, "back", false)
	hub.pad_button(1, "back", true)
	hub.pad_button(1, "back", false)
	hub.set_auto_target(false, 1)
	var i0: SimIntent = hub.intent(0)
	var i1: SimIntent = hub.intent(1)
	ok(not i0.targetManual and i1.targetManual, "the setting is per player: player two off, player one on (%s, %s)" % [str(i0.targetManual), str(i1.targetManual)])
	var w: int = SimIntent.pack2(i1)
	ok(((w >> 30) & 1) == 1 and (NetSession.predictWord(w) >> 30) & 1 == 1, "the record carries it (bit 30), a level, and a predicted tick keeps it")
	tc["enabled"] = kept_was
	SimInputData.pin_switches_off()
	print("auto_target_manual_test: %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _tick(S: SimState, hub: SimInputHub) -> Array:
	var ins: Array = []
	ins.resize(S.fighters.size())
	ins[0] = hub.intent(0)
	ins[1] = hub.intent(1)
	if SimCore.step(S, ins):
		hub.consumed()
	var ev: Array = []
	for e in S.out.fx:
		if e.type == "cue" and int(e.actor) == 0:
			ev.append("%s/%s/%s" % [String(e.kind), String(e.text), String(e.source)])
	S.out.fx.clear()
	S.out.feed.clear()
	return ev


func _run(auto_on: bool, dist_bh: float, what: String) -> void:
	var hub := SimInputHub.new()
	hub.set_humans(true, false)
	hub.pad_button(0, "back", true)
	hub.pad_button(0, "back", false)
	hub.set_auto_target(auto_on, 0)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 21, {"p1": false, "p2": true}, hub.setup().merged({"horde": true, "intro": false, "planet": 7, "planetGen": 3, "touch": 2}, true))
	for _t in range(40):
		_tick(S, hub)
	S.horde.rest = 0
	S.horde.wave = maxi(S.horde.wave, 1)
	S.horde.mix = PackedInt32Array([0, 0, 0])
	S.horde.up = 99
	var A = S.fighters[0]
	var top: float = -INF
	for j in range(-24, 25):
		top = maxf(top, WorldTerrain.groundY(S, SimWrap.wrap(A.x + float(j) * 100.0)))
	A.y = top + 12.0 * BH
	A.face = 1.0
	var k: int = SimHorde.seats
	SimHorde.fresh(S, k, String(SimHorde.packCfg(2).fighter), SimWrap.wrap(A.x + dist_bh * BH), A.y)
	var f = S.fighters[k]
	f.out = false
	SimHorde.clearBody(f.hd)
	f.hd.kind = 2
	f.hd.worth = 1000.0
	f.hd.phase = 5
	f.hd.t = S.tick + 1000
	S.horde.mark[k] = 0
	for q in range(k + 1, S.fighters.size()):
		if not S.fighters[q].out:
			DirHorde._away(S, q, "check")
	for i in range(S.horde.lane.size()):
		S.horde.lane[i] = S.tick + 100000
	S.out.fx.clear()
	var seen: Array = []
	var manual_bit: bool = false
	for t in range(60):
		f.hd.phase = 5
		f.hd.t = S.tick + 1000
		if t == 4:
			hub.pad_button(0, "west", true)
		if t == 6:
			hub.pad_button(0, "west", false)
		if hub.intent(0).targetManual:
			manual_bit = true
		for e in _tick(S, hub):
			if not seen.has(e):
				seen.append(e)
	var picked: bool = false
	var air: bool = false
	for e in seen:
		picked = picked or (e.begins_with("horde_target/") and not e.contains("fall"))
		air = air or e.begins_with("horde_blow/air")
	if auto_on:
		ok(not manual_bit and (picked or seen.any(func(e): return e.begins_with("horde_blow"))), "auto-target on, %s: the press is taken by the game, as before" % what)
	else:
		ok(manual_bit and not picked and (dist_bh > 1.5 or air or not seen.any(func(e): return e.begins_with("horde_blow/p"))), "auto-target off, %s: the game picks nobody, the press swings at the air" % what)
	SimCore.dispose(S)
