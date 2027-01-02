extends SceneTree
## The horde's enemy places as a match's own number (setup "places"; SimHorde.placesOf). Two seats and four places for 600 ticks
## on a big field planet: the same on a second run and across a rollback, and a saved match of it plays back. At the usual three
## nothing is written. The control lowers the body limit to 5, and four places are refused.
##   godot --headless --path . --script res://sim/core/tools/horde_places_check.gd

const BASE: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}
const SEATS_IDLE: Dictionary = {"p1": false, "p2": false}
const TICKS: int = 600

var fails: int = 0


func _ok(c: bool, what: String) -> void:
	if c:
		print("ok    " + what)
	else:
		fails += 1
		print("FAIL  " + what)


## Gameplay hashes every 60 ticks of a match with four places. back: at tick 240 a snapshot, 60 ticks on, restored, with the
## static number left as another match would leave it. Also [the most places on the field at once, places used].
func _run(back: bool) -> Dictionary:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11, SEATS_IDLE, BASE.merged({"places": 4}))
	var out: Dictionary = {"hashes": [], "bodies": S.fighters.size(), "places": S.hordePlaces, "end": SimHorde.placeEnd(), "most": 0, "used": {}}
	var t: int = 0
	var mark = null
	var done: bool = false
	while t < TICKS:
		if back and not done and t == 240 and mark == null:
			mark = NetSnapshot.take(S)
		if back and not done and t == 300:
			NetSnapshot.restore(S, mark)
			SimHorde.places = SimHorde.PLACES
			done = true
			t = 240
			out.hashes.resize(240 / 60)
			continue
		SimCore.step(S)
		t += 1
		var on: int = 0
		for k in range(SimHorde.seats, mini(SimHorde.seats + 4, S.fighters.size())):
			if not S.fighters[k].out:
				on += 1
				out.used[k] = true
		out.most = maxi(out.most, on)
		if t % 60 == 0:
			out.hashes.append(SimHash.stateHash(S).gameplay)
	out.stepped = SimHorde.placeEnd()
	SimCore.dispose(S)
	return out


func _init() -> void:
	var a: Dictionary = _run(false)
	var flights: int = SimHorde.flightsFor(BASE)
	_ok(a.places == 4 and a.end == 6 and a.bodies == 6 + flights, "two seats and four places: %d bodies (%d of them flight slots), places end at %d" % [a.bodies, flights, a.end])
	print("      on the field at once, at most %d; places that took the field: %d of 4" % [a.most, a.used.size()])
	var b: Dictionary = _run(false)
	_ok(a.hashes.size() == TICKS / 60 and a.hashes == b.hashes, "a second run is the same every 60 ticks")
	var c: Dictionary = _run(true)
	_ok(c.hashes == a.hashes, "a rollback of 60 ticks ends the same")
	_ok(c.stepped == 6, "the next tick after a restore puts the match's number back (places end at %d)" % c.stepped)

	var S := SimCore.createSim()
	var rec := SimReplay.recorder(S, 11, SEATS_IDLE, BASE.merged({"places": 4}))
	for t in range(240):
		rec.step([null, null])
	var rp: Dictionary = JSON.parse_string(JSON.stringify(rec.finish()))
	SimCore.dispose(S)
	var pr: Dictionary = SimReplay.play(rp)
	_ok(int(rp.setup.get("places", 3)) == 4 and pr.ok, "a saved match with four places says so and plays back (%s)" % String(pr.get("reason", "")))

	var three: Dictionary = SimReplay.header(11, BASE.merged({"places": 3}), SEATS_IDLE)
	var none: Dictionary = SimReplay.header(11, BASE, SEATS_IDLE)
	_ok(not three.setup.has("places") and not none.setup.has("places") and three.data == none.data, "at three, nothing of it is written into a saved match")

	SimHorde.placesOf({})   # the data read
	var was: int = SimHorde.placesData
	SimHorde.placesData = 4
	var D := SimCore.createSim()
	SimCore.newMatch(D, 11, SEATS_IDLE, BASE)
	_ok(D.hordePlaces == 4 and D.fighters.size() == 6 + flights, "horde.json says 4 and the setup nothing: four places (%d)" % D.hordePlaces)
	SimCore.dispose(D)
	var own: Dictionary = SimReplay.header(11, BASE.merged({"places": 3}), SEATS_IDLE)
	_ok(int(own.setup.get("places", 0)) == 3, "a setup that asks for three then is kept in the saved match")
	SimHorde.placesData = was

	SimRoster.bodyLimit = 5
	FighterData.quiet = true
	var R := SimCore.createSim()
	SimCore.newMatch(R, 11, SEATS_IDLE, BASE.merged({"places": 4}))
	_ok(R.hordeOn and R.hordePlaces == 3 and R.fighters.size() == 5 + flights, "CONTROL, the body limit at 5: four places are refused (%d places, %d bodies)" % [R.hordePlaces, R.fighters.size()])
	SimCore.dispose(R)
	FighterData.quiet = false
	SimRoster.bodyLimit = SimRoster.MAX_BODIES

	print("horde_places_check: %s" % ("ok" if fails == 0 else "%d check(s) failed" % fails))
	quit(1 if fails > 0 else 0)
