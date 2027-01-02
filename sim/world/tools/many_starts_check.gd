extends SceneTree
# horde-default: it asks for starting places only, no fight is played
## Many starting places (sim/world/starts.gd manyOn; docs/design/where-a-fight-starts.md section C): the cards dealt on the baked planets, no fights and no search.
## Run: godot --headless --path . --script res://sim/world/tools/many_starts_check.gd
## Needs Simulation's start height (data/fight/intro.json manyStarts). Each job asks for the cards with the setup's own "manyStarts", so the data's switch stays as it is.

const MATCHES := 40

var _fails: int = 0


func _say(ok: bool, what: String) -> void:
	print(("ok    " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _initialize() -> void:
	var BH: float = WorldStarts.BH
	var M: Dictionary = WorldStarts.data().many
	var nearBH: float = float(WorldStarts.data().town.nearBH)
	var jobs: int = 0
	var noTown: int = 0
	var wide: int = 0
	var cards: Dictionary = {}
	var shared: Dictionary = {}   # the same, on the planets that can serve edge and high: what the shares are read on
	var sharedN: int = 0
	var dealt: int = 0
	var twice: int = 0
	var firstOff: int = 0
	var heightBad: int = 0
	var offBad: int = 0
	var empty: int = 0
	var differs: int = 0
	for size in ["medium", "big", "small"]:
		for planet in range(1, 13):
			var setup: Dictionary = {"planet": planet, "planetGen": 3, "planetSize": size, "manyStarts": true}
			var off: Dictionary = setup.duplicate()
			off["manyStarts"] = false
			var J = WorldStarts.job(setup)
			var K = WorldStarts.job(off)
			if J == null or K == null or not J.done or not K.done:
				continue   # not in the baked file at this size
			jobs += 1
			var edge: Array = J._edgeSpots(float(M.edgeBH))
			if edge.is_empty():
				noTown += 1
			elif float(edge[0].town) > float(M.edgeBH) * BH:
				wide += 1
			for s in edge:
				if float(s.town) < nearBH * BH:
					_say(false, "planet %d %s: an edge spot %.1f bh from a house" % [planet, size, float(s.town) / BH])
			var last: String = ""
			for n in range(MATCHES):
				var got: Dictionary = J.start("surprise", n, {"mode": "duel"})
				var was: Dictionary = K.start("surprise", n, {"mode": "duel"})
				if was.has("card") or was.has("startHeight"):
					offBad += 1
				if got.is_empty():
					empty += 1
					continue
				var card: String = String(got.card)
				cards[card] = int(cards.get(card, 0)) + 1
				dealt += 1
				if not edge.is_empty():
					shared[card] = int(shared.get(card, 0)) + 1
					sharedN += 1
				if n == 0 and card != "ground":
					firstOff += 1
				if card == last and not edge.is_empty():
					twice += 1
				last = card
				var h: float = float(M.highSmallBH if size == "small" else M.highBH)
				if (card == "high") != got.has("startHeight") or (got.has("startHeight") and float(got.startHeight) != h):
					heightBad += 1
				if not was.is_empty() and str(got.arena) != str(was.arena):
					differs += 1
	print("many starts: %d planet sizes read, %d with no town spot (edge and high sit out), %d on the nearest town spot past %d bh" % [jobs, noTown, wide, int(M.edgeBH)])
	print("many starts: cards dealt ", cards)
	if jobs == 0 and WorldStarts.setName() != "new-planet":   # today's planets have had none: the check reads baked starts only, the game's menu works its own out
		print("many starts: not for these planets: the baked file serves none of them at any size, so no row is read")
		print("many_starts_check: %d failed" % _fails)
		quit(1 if _fails > 0 else 0)
		return
	_say(jobs > 0, "the baked file serves planets (%d)" % jobs)
	_say(empty == 0, "every match has a start (%d without)" % empty)
	_say(twice == 0, "no card twice running (%d)" % twice)
	_say(firstOff == 0, "the first match is a ground card (%d not)" % firstOff)
	_say(heightBad == 0, "the height is asked on the high card and only there (%d wrong)" % heightBad)
	_say(offBad == 0, "switch off: no card and no height (%d)" % offBad)
	_say(differs > 0, "the cards move the start (control: %d of %d differ from the ground deal)" % [differs, dealt])
	_say(sharedN > 0, "the shares are read on %d deals (planets with a town spot)" % sharedN)
	for c in ["ground", "edge", "high"]:
		var want: float = {"ground": 0.4, "edge": 0.4, "high": 0.2}[c]
		var got_: float = float(shared.get(c, 0)) / float(maxi(sharedN, 1))
		_say(absf(got_ - want) <= 0.03, "%s: %.3f of the deals, want %.2f within 0.03" % [c, got_, want])
	# Play again twice on a drawn planet (NetLan.redraw): some chain must land on "high up", with its height and arena; switch off, none ever asks one.
	var highs: int = 0
	var chains: int = 0
	var bare: int = 0
	var offAsk: int = 0
	for s in range(1, 121):
		for many in [true, false]:
			var su: Dictionary = {"redraw": true, "planet": 1, "planetGen": 3, "planetSize": "medium", "manyStarts": many}
			su = NetLan.redraw(NetLan.redraw(su, s), s + 100000)
			if not many:
				if su.has("startHeight"):
					offAsk += 1
				continue
			chains += 1
			if su.has("startHeight"):
				highs += 1
				if not su.has("arena") or su.get("startPicked") != true:
					bare += 1
	_say(highs > 0 and bare == 0, "Play again twice lands on high up with its arena (%d of %d chains, %d bare)" % [highs, chains, bare])
	_say(offAsk == 0, "switch off: Play again asks no height (%d)" % offAsk)
	print("many_starts_check: %d failed" % _fails)
	quit(1 if _fails > 0 else 0)
