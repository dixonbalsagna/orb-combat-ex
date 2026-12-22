extends SceneTree
## How often a swing is really asked with the walls on in Pile-On, and how far from the pivot the farthest kept body then is (Performance and Platform, 2026-12-21). Sim only,
## in the bench's "on" tree (hook-crash.mjs counts each SimSwing.clearAngle). Counts are exact and repeat; the search's ms is not a reading on a busy PC.
##   godot-run.sh --path . --script res://crash_asks.gd -- [--ticks=10800] [--seeds=3] [--out=<csv>]
## Drivers: "brawl" (Netcode's brawler bot, keeps near the start town), "roam" (the plain bot, wanders), "chase" (chase_pad.gd: flat out round the planet, turning back every
## 25 s; seat 1 follows). Seats: 1 (a human and the computer) and 2 (the LAN's two humans). No bot is a person: a real pair of players sets its own distances.

const Pad = preload("res://chase_pad.gd")


func _init() -> void:
	var ticks: int = 10800
	var seeds: int = 3
	var out: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a.begins_with("--seeds="):
			seeds = int(a.substr(8))
		elif a.begins_with("--out="):
			out = a.substr(6)
	var rows: Array = ["driver,seats,seed,tick,apart,deg,cause,us"]
	for driver in ["brawl", "roam", "chase"]:
		for seats in [1, 2]:
			for n in range(seeds):
				var seed: int = 77 + n
				var su: Dictionary = NetLan.SETUP.duplicate(true) if seats == 2 else {"planet": 7, "touch": 3, "planetGen": 3}
				su["horde"] = true
				var S := SimCore.createSim()
				SimCore.newMatch(S, seed, {"p1": false, "p2": seats == 1}, su)
				if SimField._F != null:
					WorldField.bakeStep(SimField._F, 1 << 40)
				NetBot.brawler = driver == "brawl"
				var bots: Array = [NetBot.new(seed, 0), NetBot.new(seed, 1)]
				ChaseT.s = {}
				var asks: int = 0
				var t: int = 0
				while t < ticks and not SimCore.ended(S):
					var ins: Array = [null, null, null, null, null]
					for seat in range(seats):
						if driver == "chase":
							ins[seat] = Pad.intent(S, seat, t)
						else:
							var packed: int = bots[seat].next()
							ins[seat] = NetSession.intentOf(packed, bots[seat].word)
					SimCore.step(S, ins)
					S.out.fx.clear()
					S.out.feed.clear()
					if int(ChaseT.s.get("k_clear_n", 0)) > 0:
						asks += 1
						rows.append("%s,%d,%d,%d,%d,%d,%d,%d" % [driver, seats, seed, t, ChaseT.s.get("k_apart", 0), ChaseT.s.get("k_deg", 0), ChaseT.s.get("k_cause", 0), ChaseT.s.get("k_clear", 0)])
					ChaseT.s = {}
					t += 1
				print("ASKS match %s seats %d seed %d: %d ticks, %d ticks with an ask" % [driver, seats, seed, t, asks])
				if out != "":   # written as it goes, so a stopped run still has its matches
					var f := FileAccess.open(out, FileAccess.WRITE)
					f.store_string("\n".join(rows) + "\n")
					f.close()
	print("ASKS done")
	quit(0)
