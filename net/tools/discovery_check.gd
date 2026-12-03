extends SceneTree
## NetDiscovery over real UDP sockets (net/discovery_udp.gd). CI ONLY: it opens two ports, so it never runs on Orb's PC (the rule for
## enet_check). A host on 127.0.0.1 (NetDiscovery.PORT) and a joiner on 127.0.0.2 (another port) in one process; the joiner asks the
## host's address (a loopback stands in for the home network's broadcast) once a second, for up to 3 s. Passes if the joiner lists the
## host's game exactly once, waiting. The rules on what is listed are lan_check's, on an in-memory network, so they run anywhere.
##   godot --headless --path . --script res://net/tools/discovery_check.gd [-- --negative-control]
## --negative-control: the host isn't hosting, so nothing may be listed; it passes only if the joiner lists nothing. Nothing here prints
## a code or an address.
## Then, while the host holds its port, it provokes the two failures a player's PC can meet (the discovery port taken, the game's port
## taken), so the engine's own error lines for them land in this run's Godot log, which net/tools/addr_check.gd (the next CI row) scans
## for an address (Legal RL-338). Whether each was refused is printed; it doesn't decide the verdict.

func _init() -> void:
	var negative: bool = OS.get_cmdline_user_args().has("--negative-control")
	var hl := NetDiscoveryUdp.new(NetDiscovery.PORT, "127.0.0.1")
	var jl := NetDiscoveryUdp.new(NetDiscovery.PORT + 10, "127.0.0.2")
	if hl.failed != "" or jl.failed != "":
		print("FAIL  a discovery port didn't open (host %s, joiner %s)" % [hl.failed == "", jl.failed == ""])
		quit(1)
		return
	jl.broadcastTo = "127.0.0.1"
	var host := NetDiscovery.new(hl, "127.0.0.1")
	host.hosting = not negative
	var joiner := NetDiscovery.new(jl, "127.0.0.2")
	joiner.finding = true
	var t0: int = Time.get_ticks_msec()
	var listed: Array = []
	while Time.get_ticks_msec() - t0 < 3000:
		var now: float = float(Time.get_ticks_msec() - t0)
		host.poll(now)
		joiner.poll(now)
		listed = joiner.list(now)
		if not negative and listed.size() > 0 and now > 1500.0:
			break
		OS.delay_msec(16)
	if not negative:
		var taken := NetDiscoveryUdp.new(NetDiscovery.PORT, "127.0.0.1")   # a second discovery port where the host has one
		var game := NetEnetTransport.listen("127.0.0.1", NetDiscovery.PORT)   # the game's host on a port in use
		print("  provoked: a second discovery port refused %s; a game host on a port in use refused %s" % [taken.failed != "", game.failed != ""])
		taken.close()
		if game.failed == "":   # a host that never opened has nothing to close
			game.close()
	hl.close()
	jl.close()
	var right: bool = listed.size() == 1 and String(listed[0].code) == NetDiscovery.codeOf("127.0.0.1") and String(listed[0].state) == "waiting"
	if negative:
		print("%s  negative control: a PC not hosting answered nothing, the joiner listed %d game(s)" % ["PASS" if listed.is_empty() else "FAIL", listed.size()])
		quit(0 if listed.is_empty() else 1)
		return
	print("%s  discovery over UDP: the joiner listed %d game(s), the host's %s" % ["PASS" if right else "FAIL", listed.size(), "once, waiting" if right else "not as sent"])
	quit(0 if right else 1)
