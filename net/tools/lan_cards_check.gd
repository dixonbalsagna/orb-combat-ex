extends SceneTree
## UI's network cards driven by NetLan's own states (docs/ui/lan-cards.md section 8a; the EP's A2 brief, 2026-12-03). Two PCs in one
## process, each a NetLanLink (net/lan_link.gd) over a stand-in game, joined by in-memory links (the game link, and the home network's
## discovery on a NetDiscovery.Bus), each with UI's own HUD (UiHud), whose cards the rows read. The HUDs are pressed as a player presses
## them (their rows, the code's letters, the pause card's entries); nothing calls UiHud.net_state but the link. No socket is opened.
##   godot --headless --path . --script res://net/tools/lan_cards_check.gd [-- --negative-control]
## Rows:
##   host: Host, I understand, the waiting card with this PC's code (the stream's), the friend heard, the match, the tags;
##   join: the list with the host's code, calling it, building the host's world, the warning page held until its press, getting ready,
##         the match on both PCs, the tags;
##   the six failures (no_answer, port, version, files, world, slow), each on the failure card with Legal's line;
##   out of step: the card on both, and that a report was saved;
##   play again, in a one-on-one and in a Pile-On (each named in its setup, so Orb's state, whose horde switch makes a match that names no mode a
##         Pile-On, still plays both): the match-over card, the one who pressed waits, the other sees the friend wants to, both press, the rematch
##         starts on both and the card closes. The one-on-one ends on a K.O.; the Pile-On on the run's own end, reached by the sim (_endHook);
##   play again, the joiner first: the host's next match takes 2.5 s, then 20 s, longer than the joiner waits for a first call (2 s here), in one step
##         with no frame in it, and then the joiner's own takes 2.5 s: the joiner's card never fails, the next match starts on both and agrees, and both cards close. The
##         same online with the joiner's the longer, where each PC must hear "starting" again: the link says "online_connecting" between the two matches;
##   cancel: the stream says off and never starting, no match starts, the game's ticks are its own;
##   aura (NP-02): each player's look in the hello, the friend's cleaned on arrival (garbage on the wire arrives as the fighter's own), never in
##         the match key or a hash; the match starts and agrees as ever;
##   waves (rulings-2026-12-20 section 4): the joiner builds the host's wave count, its warning card says it, the match keys hold it, and an
##         offer of more than 12 is refused;
##   pace (docs/combat/game-speed.md): the same for the host's attack speed, and an offer of a speed this game has no set for is refused;
##   dials (data/biomes/dials.json): the joiner takes the host's planet-dial step, the match keys hold it, and an offer of a step past the
##         data's table is refused;
##   online (docs/net/plans/online-webrtc.md, part b): the code swap with the WebRTC side a stand-in (FakeRtc: descriptions like the add-on's,
##         an in-memory link once each side holds the other's): the host's offer code and the joiner's reply carry only the internet address,
##         a paste of junk, of the wrong kind or for an earlier code is refused with its reason, then the warning, the match on both and
##         agreement; no code, address or description in the state log or the LAN log; and no_internet, no_webrtc and no_route (refused, and
##         waited out) on the failure card;
##   online by the cards, in a one-on-one and in a Pile-On: both PCs' players press their way from Play online to the match, the codes carried from one clipboard to the other's,
##         and the friend leaves; and online with the host still building when the two connect: the joiner's card says the world is being built and it waits, and a host that stops
##         saying anything is given up on only past REMATCH_GIVE_UP_MS;
##   a web build (ADR 0016: no browser version; the internal web build is a test tool): it offers neither Online nor the home network, and a
##         native build offers the home network;
##   lost (Orb's LAN test of d0e047ef): a link that closes before the match fails both cards ("lost"), never "getting ready" for ever;
##   build progress (Orb's LAN test of d0e047ef: a big planet looked hung): with a game that says how far its build is, the host's waiting
##         state carries its own build's percent, the joiner's building state its own, rising, and the host's "friend is here" state the
##         friend's, said by the joiner once a second; then the match starts on both as before;
##   Reduce flashing (Legal RL-362): a joining PC whose saved setting is off plays with it on and locked, and has its choice back on leaving.
##   held at the cards (Orb's LAN test of fdc0ed4d, 2026-12-10): each stand-in game holds its sim as main.gd does from the HUD's signals (the
##         start menu says it's open as How to play does; the pause menu, the match-over card with it), and a held game's frame goes to the
##         link's idle(), as SimHost.advance does. The host, held at its waiting card, opens its link and runs no tick; a joiner reaches it
##         (the host's card says its friend is here) with neither PC ticking, then both start, their cards close, their games run and agree;
##         and Play again pressed on both held match-over cards starts the next match on both (a one-on-one and a Pile-On).
##   an end corrected by a late press (docs/net/own-ending.md), in a one-on-one and in a Pile-On, with the HUDs shown the game as main.gd shows it (the new ticks' events,
##         then the state): one PC goes quiet and the other's match ends on a guess; its result card comes up after its 3 seconds, holds its game, and Play again is
##         pressed on it. The late press then undoes the end: the card closes by itself, the game runs on both, and nothing is left waiting. At the real end both cards
##         come up, the friend's Play again alone starts nothing, and both start the next match. And an end only the corrected run has: its result card still comes up
##         on the PC whose first run had none.
## --negative-control: the states held back (NetLan.statesOff): the host's code, the list and a failure card can't appear, so those rows
## must fail; with a host's link opened on its first tick only (NetLan.listenEarly off, fdc0ed4d's), the held host and held join rows must
## fail (the joiner gets no answer); with a PC held before its match's first tick saying it's paused (NetLan.quietBefore off, fdc0ed4d's,
## and a pause heard then counted and kept into the match), the held join row must fail (each waits on the other's pause), and so must the held
## Play again row with it off from the match-over card on; and with Play again kept on an end that is undone (NetLan.againLoose), the corrected end's row must fail;
## and with a native build read as the web build, the web build's row must fail; and with a joiner's wait counted from its first call through a rematch
## (NetLan.rematchWaitOld, with "again" said once, NetLan.againOnce, as on 09f9b7992), the joiner-first Play again row must fail.
## With the states held back the online cards' row must fail; with a friend who quits mid-match read as friend_left (NetLan.byeIsLeft) it must fail too; and with an online
## joiner's wait as it was (NetLan.onlineWaitOld) the slow host's row must.
## It passes only if each does.

const ARENA: Dictionary = {"v2": [true, true], "assists": [[], []], "intro": false, "horde": false, "world": "arena"}   # quick to build; the menu's planet is the game's business
const HOST_AT: String = "192.168.1.20"
const JOIN_AT: String = "192.168.1.7"
const NOBODY_AT: String = "192.168.1.99"
const BUILD_FRAMES: int = 20   # the stand-in game builds a match over this many frames, as a planet loads
const PROGRESS_FRAMES: int = 300   # ... in the build-progress row: five seconds of frames, so the joiner says how far it is several times
const DIR: String = "user://lan_cards_check"
## The two modes a row names (what the menus' mode adds to the host's setup). A setup that names none reads the horde switch (data/fight/horde.json),
## so in Orb's state, where it is on, a row that named none would play a Pile-On and stage a one-on-one's end in it.
const ONE_ON_ONE: Dictionary = {"horde": false}
const PILE_ON: Dictionary = {"horde": true}
const PILE_ON_END_FRAMES: int = 3600   # the most a Pile-On row waits for the pack to put both players down (60 s of the game)

var fails: int = 0
var clockMs: float = 0.0
var bus: NetDiscovery.Bus
var wire: Array = []   # [host to joiner, joiner to host]
var rtcs: int = 0      # stand-in WebRTC sides made (each its own ICE user name)
const ONLINE_HOST: String = "203.0.113.5"   # the online rows' internet addresses: documentation ones
const ONLINE_JOIN: String = "203.0.113.7"


## The SimHost's part the link reads and sets.
class Host:
	var S: SimState
	var setup_used: Dictionary = {}
	var lan = null
	var load_drops: int = 0   # SimHost's


## main.gd's part for the link (lan_match, lan_start, lan_building, lan_end, lan_reduced), building the match over frames.
class Game:
	var host := Host.new()
	var hud: UiHud
	var left: int = 0
	var job: Array = []
	var starts: int = 0
	var buildFrames: int = BUILD_FRAMES
	var aura: Dictionary = {}     # this PC's player's look (the aura row), as main.gd's HUD would give it
	var progressOn: bool = false   # the build-progress row: this game says how far its build is (main.gd's lan_build_progress)
	var deafTo: String = ""   # this PC was built without this setup key: it carries it and its sim never reads it
	var bendWorld: bool = false   # this PC's world comes out different (the world failure)
	var ended: int = 0
	var held: bool = false        # the held rows: SimHost.paused, as main.gd keeps it from the HUD's signals (_hold_for_overlay and the pause menu's)
	var _resume: bool = false
	var linkTicks: int = 0        # ticks the game ran through the link
	var mode: Dictionary = {}     # what the menus' mode adds to the host's setup ({"horde": true}: a Pile-On)
	var oneStep: bool = false     # this PC's next build has no frame in it (a planet's last load step): _frames leaves its link alone while it builds

	func hold() -> void:
		_resume = held
		held = true

	func release() -> void:
		held = _resume

	func _init() -> void:
		host.S = SimCore.createSim()
		SimCore.newMatch(host.S, 99, {"p1": true, "p2": true}, ARENA)   # the demo match the menu opens over
		host.setup_used = ARENA.duplicate(true)

	func lan_match(_cfg: Dictionary) -> Dictionary:
		var su: Dictionary = ARENA.duplicate(true)
		su.merge(mode, true)
		return {"seed": 4242, "setup": su}

	func lan_start(seed: int, ai: Dictionary, setup: Dictionary, _slot: int) -> void:
		job = [seed, ai, setup]
		starts += 1
		left = buildFrames

	func lan_building() -> bool:
		return left > 0

	## Back on the loading screen (main._on_loading_back, SimHost.cancel_load): the build is dropped part-way; the match loaded is the one before it.
	func drop_load() -> void:
		if left > 0:
			host.load_drops += 1
		left = 0
		job = []

	func lan_aura() -> Dictionary:
		return aura

	func lan_build_progress() -> float:
		return (1.0 - float(left) / float(buildFrames)) if progressOn and left > 0 else -1.0

	func lan_end() -> void:
		ended += 1

	func lan_reduced() -> bool:
		return UiData.rf_locked() and hud != null and bool(hud.opts.get("reduce_flashing", false))

	func frame() -> void:
		if left > 0:
			left -= 1
			if left == 0:
				var read: Dictionary = job[2]
				if deafTo != "":
					read = read.duplicate(true)
					read.erase(deafTo)
				SimCore.newMatch(host.S, int(job[0]), job[1], read)
				host.setup_used = (job[2] as Dictionary).duplicate(true)
				if bendWorld:
					var b = host.S.base
					b[0] = b[0] + 1.0
					host.S.base = b


## A link the lost row can cut: closed (isOpen false), and nothing goes either way, as when ENet drops a peer.
class Cut extends NetLinkTransport:
	var cut: bool = false

	func isOpen() -> bool:
		return not cut

	func send(now: float, pk: Dictionary) -> void:
		if not cut:
			super.send(now, pk)

	func receive(now: float) -> Array:
		return [] if cut else super.receive(now)


## The WebRTC side's stand-in for the online rows (NetOnline drives it as it drives NetWebRtc): a description like the add-on's, with a home
## stand-in host candidate and a documentation internet address (none: the address server never answered), gathered over a few frames; and a
## connection once each side holds the other's description, on the row's in-memory links. mode "blocked": it fails a while after it has the
## other's description; "silent": it neither connects nor fails. No socket and no address server.
class FakeRtc:
	var pair: Dictionary
	var wires: Array
	var ufrag: String
	var home: String
	var public: String
	var mode: String
	var offer: bool = false
	var remote: String = ""
	var closed: bool = false
	var polls: int = 0
	var tr = null

	func _init(pair_: Dictionary, wires_: Array, ufrag_: String, home_: String, public_: String, mode_: String) -> void:
		pair = pair_
		wires = wires_
		ufrag = ufrag_
		home = home_
		public = public_
		mode = mode_

	func begin(offer_: bool, remoteSdp: String) -> void:
		offer = offer_
		pair[ufrag] = self
		if not offer:
			remote = _ufragOf(remoteSdp)

	func answer(remoteSdp: String) -> void:
		remote = _ufragOf(remoteSdp)

	func poll() -> void:
		polls += 1

	func local() -> Dictionary:
		var hex: Array = []
		for i in range(32):
			hex.append("%02X" % ((i * 7 + ufrag.unicode_at(3)) & 0xFF))
		var lines: Array = ["v=0", "o=rtc 1 0 IN IP4 127.0.0.1", "s=-", "t=0 0", "a=group:BUNDLE 0", "a=setup:" + ("actpass" if offer else "active"),
			"a=ice-ufrag:" + ufrag, "a=ice-pwd:abcdefghijklmnopqrstuv", "a=fingerprint:sha-256 " + ":".join(hex), "m=application 9 UDP/DTLS/SCTP webrtc-datachannel", "a=mid:0"]
		var cands: Array = ["a=candidate:1 1 UDP 2122317823 %s 50000 typ host" % home]
		if public != "":
			cands.append("a=candidate:2 1 UDP 1686052607 %s 50000 typ srflx raddr %s rport 50000" % [public, home])
		return {"sdp": "\r\n".join(lines) + "\r\n", "cands": cands if polls >= 2 else [], "done": polls >= 3}

	func connected() -> bool:
		var o = pair.get(remote) if remote != "" else null
		return not closed and mode == "" and o != null and not o.closed and o.remote == ufrag

	func failed() -> bool:
		return closed or (mode == "blocked" and remote != "" and polls > 120)

	func transport():
		if tr == null and connected():
			tr = Cut.new(wires[0] if offer else wires[1], wires[1] if offer else wires[0], true)
		return tr

	func close() -> void:
		closed = true

	static func _ufragOf(sdp: String) -> String:
		for l in sdp.split("\r\n"):
			if l.begins_with("a=ice-ufrag:"):
				return l.substr(12)
		return ""


## A hello rewritten on its way to the joiner: another version, another match, or an input wait past the limit.
class Tamper extends NetLinkTransport:
	var mode: String = ""

	func send(now: float, pk: Dictionary) -> void:
		if str(pk.get("hs", "")) == "hello":
			pk = pk.duplicate()
			match mode:
				"version":
					pk["v"] = NetHandshake.PROTO + 1
				"files":
					pk["match"] = "x"
				"slow":
					pk["delay"] = 99
				"aura":
					pk["aura"] = {"pattern": "x".repeat(400), "colour": 7, "more": [1, 2, 3]}   # nothing a copy of the game would send
				"waves":
					var o: Dictionary = (pk.get("offer", {}) as Dictionary).duplicate(true)
					if o.has("setup"):
						o.setup["waves"] = 99   # past the most a host can set
						pk["offer"] = o
				"pace":
					var op: Dictionary = (pk.get("offer", {}) as Dictionary).duplicate(true)
					if op.has("setup"):
						op.setup["pace"] = "no such set"
						pk["offer"] = op
				"dial":
					var od: Dictionary = (pk.get("offer", {}) as Dictionary).duplicate(true)
					if od.has("setup"):
						od.setup["dialClimate"] = 3   # past the data's table
						pk["offer"] = od
				"ground", "kind", "noground":
					var og: Dictionary = (pk.get("offer", {}) as Dictionary).duplicate(true)
					if og.has("setup"):
						if mode == "ground":
							og.setup["arena"] = {"cols": 2401}   # a ring of no size the game has
						elif mode == "kind":
							og.setup["startKind"] = "no such ground"
						else:
							og.setup.erase("arena")   # the picked ring lost on the way
						pk["offer"] = og
				"aura_colour":
					pk["aura"] = {"pattern": "blue_jump_sparks", "colour": "not_a_colour"}
		super.send(now, pk)


class PC:
	var game: Game
	var link: NetLanLink
	var hud: UiHud
	var states: Array = []
	var hook: Callable   # (S, t) -> void on this PC's session, set once it starts
	var hooked: bool = false
	var press := SimIntent.new()   # what this PC's player holds
	var shown: bool = false        # the HUD is shown the game (_show): the new ticks' events, then the state
	var ends: int = 0              # ... the ends those events told it of (ko, horde_over)
	var tr: NetTransport = null     # its game link (the lost row cuts it)


func ok(c: bool, s: String) -> void:
	print("  %s  %s" % ["ok  " if c else "FAIL", s])
	if not c:
		fails += 1


func _initialize() -> void:
	var negative: bool = OS.get_cmdline_user_args().has("--negative-control")
	print("Orb Combat EX LAN cards check   Godot %s   %s" % [Engine.get_version_info().string, "negative control" if negative else "UI's cards on NetLan's states"])
	DirAccess.make_dir_recursive_absolute(DIR)
	UiPrefs.path = "user://ui_prefs_lan_cards_check.json"
	if FileAccess.file_exists(UiPrefs.path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(UiPrefs.path))
	UiData.set_feature("menu_modes", true)
	UiData.set_feature("menus_rail", true)
	if negative:
		NetLan.statesOff = true
		var before: int = fails
		await _hostRows()
		var hostMissed: int = fails - before
		before = fails
		await _joinRows()
		var joinMissed: int = fails - before
		before = fails
		await _failureRow("port", {"hostPort": false})
		var failMissed: int = fails - before
		NetLan.statesOff = false
		NetLan.listenEarly = false   # fdc0ed4d's host: its link opens on its first tick only
		before = fails
		await _heldHostRow()
		var earlyHost: int = fails - before
		before = fails
		await _heldJoinRow()
		var earlyJoin: int = fails - before
		NetLan.listenEarly = true
		NetLan.quietBefore = false   # fdc0ed4d's held PC: it says it's paused before its match's first tick, and a pause heard then counts and is kept
		before = fails
		await _heldJoinRow()
		var quietJoin: int = fails - before
		NetLan.quietBefore = true
		before = fails
		await _heldAgainRow(true)
		var quietAgain: int = fails - before
		NetLan.rematchWaitOld = true   # 09f9b7992's: a joiner's wait counted from its first call, through a rematch
		NetLan.againOnce = true        # ... and "again" said once. Without this a repeat, sent before the host's build starts and read after the joiner's, counts as hearing the host
		before = fails
		await _joinerFirstRow(150)
		var oldWait: int = fails - before
		NetLan.rematchWaitOld = false
		NetLan.againOnce = false
		print("  with a joiner's wait counted from its first call, %d joiner-first Play again row failed" % oldWait)
		NetLan.againLoose = true   # Play again kept on an end that is undone, and sent before it's sure
		before = fails
		await _undoneRow(false)
		var loose: int = fails - before
		NetLan.againLoose = false
		NetOnlineCode.testBreak = "host"   # home host candidates carried into the online codes
		before = fails
		await _onlineRow()
		var homeCarried: int = fails - before
		NetOnlineCode.testBreak = ""
		before = fails
		_webBuildRow(true)
		var webMissed: int = fails - before
		NetLanLink.dropBlind = true   # a dropped build handed over as if built
		before = fails
		await _dropRows()
		var dropMissed: int = fails - before
		NetLanLink.dropBlind = false
		print("  with a dropped build read as built, %d dropped-build rows failed" % dropMissed)
		NetLan.statesOff = true
		before = fails
		await _onlineCardsRow(ONE_ON_ONE)
		var cardsMissed: int = fails - before
		NetLan.statesOff = false
		print("  with the states held back, %d of the online cards' rows failed" % cardsMissed)
		NetLan.byeIsLeft = true
		before = fails
		await _onlineCardsRow(ONE_ON_ONE)
		var byeMissed: int = fails - before
		NetLan.byeIsLeft = false
		print("  with a mid-match quit read as friend_left, %d of the online cards' rows failed" % byeMissed)
		NetLan.onlineWaitOld = true
		before = fails
		await _onlineSlowHostRow()
		var slowMissed: int = fails - before
		NetLan.onlineWaitOld = false
		print("  with an online joiner's wait as it was, %d slow-host rows failed" % slowMissed)
		print("  with home candidates carried into the online codes, %d of the online rows failed" % homeCarried)
		print("  with a native build read as the web build, %d web build row failed" % webMissed)
		print("  with Play again kept on an end that is undone, %d of the corrected end's rows failed" % loose)
		fails = 0
		var all: bool = hostMissed > 0 and joinMissed > 0 and failMissed > 0 and earlyHost > 0 and earlyJoin > 0 and quietJoin > 0 and quietAgain > 0 and loose > 0 and homeCarried > 0 and webMissed > 0 and dropMissed > 0 and oldWait > 0 and cardsMissed > 0 and byeMissed > 0 and slowMissed > 0
		print("%s  negative control: with the states held back the host's code, the list and the failure card were missed (%d, %d and %d rows failed); with the host's link opened on its first tick only the held host and held join rows failed (%d and %d); with a held PC saying it's paused before its match began the held join and held Play again rows failed (%d and %d)" % [
			"PASS" if all else "FAIL", hostMissed, joinMissed, failMissed, earlyHost, earlyJoin, quietJoin, quietAgain])
		quit(0 if all else 1)
		return
	await _hostRows()
	await _joinRows()
	for r in [["no_answer", {"nobody": true}], ["port", {"hostPort": false}], ["version", {"tamper": "version"}], ["files", {"tamper": "files"}],
			["world", {"bend": true}], ["slow", {"tamper": "slow"}]]:
		await _failureRow(String(r[0]), r[1])
	await _outOfStepRow()
	await _startHeightRow()
	ok(NetOffer.check(NetOffer.of(1, {}, {})) == "" and NetOffer.check(NetOffer.of(1, {}, {"places": 6})) != "",
		"the other PC's setup may not name the number of enemy places: it is each PC's own data")
	for mode in [ONE_ON_ONE, PILE_ON]:
		await _againRow(mode)
	await _heldHostRow()
	await _heldJoinRow()
	for mode in [ONE_ON_ONE, PILE_ON]:
		await _heldAgainRow(false, mode)
	for frames in [[150, BUILD_FRAMES], [1200, BUILD_FRAMES], [BUILD_FRAMES, 150]]:
		await _joinerFirstRow(frames[0], frames[1])
	for mode in [ONE_ON_ONE, PILE_ON]:
		await _freshLinkRow(mode)
	for mode in [ONE_ON_ONE, PILE_ON]:
		await _undoneRow(false, mode)
		await _undoneRow(true, mode)
		await _missedRow(false, mode)
		await _missedRow(true, mode)
	await _cancelRow()
	await _leaveRow()
	await _dropRows()
	await _silentCardRow()
	await _buildRow()
	await _progressRow()
	await _lostRow()
	await _goneAfterEndRow()
	await _auraRow()
	await _wavesRow()
	await _dialRow()
	await _paceRow()
	await _groundRow()
	await _onlineRow()
	for mode in [ONE_ON_ONE, PILE_ON]:
		await _onlineCardsRow(mode)
	await _onlineSlowHostRow()
	await _onlineAgainRow()
	await _onlineFailRows()
	await _onlineOnlyRow()
	_webBuildRow()
	await _rfRow()
	print("LAN CARDS: %d check(s) failed" % fails)
	quit(1 if fails > 0 else 0)


## A PC: its stand-in game, its link (this home-network address, the shared discovery, the in-memory game link) and its HUD.
func _pc(me: String, host: bool, opts: Dictionary) -> PC:
	var pc := PC.new()
	pc.game = Game.new()
	pc.game.bendWorld = bool(opts.get("bend", false)) and not host
	pc.link = NetLanLink.new(pc.game)
	pc.link.me = me
	pc.link.lanOn = not bool(opts.get("onlineOnly", false))
	pc.link.clock = func() -> float: return clockMs
	pc.link.saveDir = ProjectSettings.globalize_path(DIR)
	pc.link.giveUpMs = 2000.0
	pc.link.discoveryFn = func(addr: String) -> NetDiscovery.Link: return bus.join(addr)
	pc.link.openFn = func(isHost: bool, addr: String) -> NetTransport:
		if isHost and not bool(opts.get("hostPort", true)):
			return null   # the port is taken
		if not isHost and addr == NOBODY_AT:
			return NetLinkTransport.new(NetLoopback.Link.new(1.0, 0.0, 0.0, 31), NetLoopback.Link.new(1.0, 0.0, 0.0, 33), true)   # nobody there
		if isHost and opts.has("tamper"):
			var t := Tamper.new(wire[0], wire[1], true)
			t.mode = String(opts["tamper"])
			return t
		var ct := Cut.new(wire[0] if isHost else wire[1], wire[1] if isHost else wire[0], true)
		pc.tr = ct
		return ct
	pc.game.mode = opts.get("mode", {})
	if bool(opts.get("progress", false)):
		pc.game.progressOn = true
		pc.game.buildFrames = PROGRESS_FRAMES
	pc.hud = UiHud.new()
	pc.hud.size = Vector2(1280, 800)
	root.add_child(pc.hud)
	await process_frame
	pc.hud.setup(["protagonist", "anti_hero"], ["ONE", "TWO"])
	pc.hud.hub.model(0).ai = false
	pc.hud.hub.model(1).ai = false
	pc.game.hud = pc.hud
	pc.hud.lan_link = pc.link
	var st: Array = pc.states
	var h: UiHud = pc.hud
	pc.link.onState = func(d: Dictionary) -> void:
		st.append(d.duplicate(true))
		h.net_state(d)
	if bool(opts.get("held", false)):   # main.gd's wiring: How to play (the start menu says it's open the same way) and Settings hold the sim and give back the pause they found; the pause menu holds it until it closes
		var g: Game = pc.game
		pc.hud.howto_opened.connect(func(_first: bool) -> void: g.hold())
		pc.hud.howto_closed.connect(func(_first: bool) -> void: g.release())
		pc.hud.settings_opened.connect(g.hold)
		pc.hud.settings_closed.connect(g.release)
		pc.hud.pause_menu_opened.connect(func() -> void: g.held = true)
		pc.hud.pause_menu_closed.connect(func(_why: String) -> void: g.held = false)
	pc.hud.show_start_menu(false)
	return pc


func _fresh() -> void:
	UiData.rf_net_lock = false   # each row's PCs start outside network play
	bus = NetDiscovery.Bus.new()
	var prof: Dictionary = NetLoopback.PROFILES["lan"]
	wire = [NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 21), NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 23)]


## n frames of both games: the build, the link's poll, a tick through the link once the game hands its ticks over, the HUD.
func _frames(pcs: Array, n: int, until: Callable = Callable()) -> int:
	for i in range(n):
		clockMs += 1000.0 / 60.0
		for pc in pcs:
			pc.game.frame()
			if pc.game.oneStep and pc.game.left > 0:
				continue
			pc.link.poll()
			var l = pc.game.host.lan
			if l != null:
				if pc.hook.is_valid() and not pc.hooked and l.net != null and l.net.session != null:
					pc.hooked = true
					l.net.session.perturb = pc.hook
				if pc.game.held:
					l.idle()   # SimHost.advance while paused
				else:
					l.tick(pc.press)
					pc.game.linkTicks += 1
			if pc.shown:
				_show(pc)
			pc.hud.advance(1.0 / 60.0)
		if until.is_valid() and bool(until.call()):
			return i + 1
	return n


## The HUD as main.gd keeps it: this frame's events, drained, then the state.
func _show(pc: PC) -> void:
	var S: SimState = pc.game.host.S
	for e in S.out.fx:
		if str(e.type) == "ko" or (str(e.type) == "cue" and str(e.kind) == "horde_over"):
			pc.ends += 1
	pc.hud.consume_all(S.out.fx.duplicate())
	S.out.fx.clear()
	S.out.feed.clear()
	UiSimBridge.patch(pc.hud, S)


func _row(hud: UiHud, id: String) -> bool:
	var rows: Array = hud._menu_rows()
	var i: int = rows.find(id)
	if i < 0:
		return false
	hud._menu_focus = i
	hud.menu_action("accept")
	return true


func _words(hud: UiHud) -> String:
	var out := ""
	for ln in hud.lan.view()["lines"]:
		out += str(ln["t"]) + " | "
	return out


func _names(pc: PC) -> Array:
	return pc.states.map(func(x): return String(x.state))


## The host's PC on its own: Host, I understand, then the waiting card with this PC's code.
func _hostUp(pc: PC) -> bool:
	return _row(pc.hud, "lan") and _row(pc.hud, "host") and _row(pc.hud, "start")


func _hostRows() -> void:
	_fresh()
	var h: PC = await _pc(HOST_AT, true, {})
	var pressed: bool = _hostUp(h)
	_frames([h], BUILD_FRAMES + 10)
	var code: String = NetDiscovery.codeOf(HOST_AT)
	var waiting: bool = h.hud.lan.card == "waiting" and h.hud.lan.code == code and str(h.hud.lan.view().get("code", "")) == code   # drawn large on the card
	var handed: bool = h.game.starts == 1 and h.game.host.lan == h.link.lan and h.link.lan != null
	ok(pressed and waiting and handed,
		"host: Host and I understand build the match and hand the game's ticks to the link; the waiting card shows this PC's code from the stream (%s %s %s; card %s, words %s; %s)" % [pressed, waiting, handed, h.hud.lan.card, _words(h.hud).length() > 0, str(_names(h))])
	await _done([h])


func _join(opts: Dictionary = {}) -> Array:
	_fresh()
	var h: PC = await _pc(HOST_AT, true, opts)
	var j: PC = await _pc(JOIN_AT, false, opts)
	_hostUp(h)
	_frames([h, j], BUILD_FRAMES + 5)
	_row(j.hud, "lan")
	_row(j.hud, "join")
	var code: String = NetDiscovery.codeOf(HOST_AT)
	_frames([h, j], 180, func() -> bool: return j.hud._menu_rows().has("game:" + code))
	return [h, j, code]


## The build in the hello, through NetLan's own start (lan_check's rows stop at the handshake): each PC reads its own stamp. One commit, or
## a host with no stamp, plays; two commits show the version card. The stamp is changed between the host's start and the joiner's.
func _buildRow() -> void:
	for row in [["6a30b4c", "6a30b4c"], ["unknown", "6a30b4c"], ["6a30b4c", "9f8e7d6"]]:
		NetLan.stampFor = {"commit": row[0]}
		var p: Array = await _join()
		var h: PC = p[0]
		var j: PC = p[1]
		NetLan.stampFor = {"commit": row[1]}   # the joiner reads its own as its match starts
		_row(j.hud, "game:" + String(p[2]))
		_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP or j.hud.lan.card == "failed")
		if row[0] != row[1] and row[0] != "unknown":
			_frames([h, j], 60)
			var hw: String = h.link.lan.net.hs.failReason if h.link.lan.net != null else "(no link)"
			ok(j.hud.lan.card == "failed" and j.hud.lan.reason == "version" and hw == "version" and not j.hud.lan.in_match and not h.hud.lan.in_match,
				"builds: host %s, joiner %s: refused on both, on the version card (joiner %s %s, host %s)" % [row[0], row[1], j.hud.lan.card, j.hud.lan.reason, hw])
		else:
			_row(j.hud, "start")
			_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
			var got: Array = [h.link.lan.net.hs.commit if h.link.lan.net != null else "?", j.link.lan.net.hs.commit if j.link.lan.net != null else "?"]
			ok(h.hud.lan.in_match and j.hud.lan.in_match and got == ["" if row[0] == "unknown" else row[0], row[1]],
				"builds: host %s, joiner %s: they play, each hello with its own stamp's commit (%s)" % [row[0], row[1], str(got)])
		await _done([h, j])
	NetLan.stampFor = {}


func _joinRows() -> void:
	var p: Array = await _join()
	var h: PC = p[0]
	var j: PC = p[1]
	var code: String = p[2]
	var listed: bool = j.hud.lan.card == "looking" and j.hud._menu_rows().has("game:" + code)
	_row(j.hud, "game:" + code)
	var calling: bool = j.hud.lan.card == "calling" and _words(j.hud).contains(code)
	_frames([h, j], 30, func() -> bool: return _names(j).has("join_building"))
	var building: bool = _names(j).has("join_building") and _words(j.hud).contains("Building the world")
	_frames([h, j], 120, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	var warn: bool = j.hud._menu_page == UiMenu.PAGE_SETUP and str(j.hud._menu_cfg.get("mode", "")) == "lan_join"
	_frames([h, j], 60)
	var held: bool = j.link.lan.net != null and j.link.lan.net.session == null and h.hud.lan.card == "ready"
	ok(listed and calling and building and warn and held,
		"join: the host's game listed by its code, calling it, building the host's world, then the warning page, held there (and the host's card says its friend is here) until the press (%s %s %s %s %s; %s)" % [listed, calling, building, warn, held, str(_names(j))])
	_row(j.hud, "start")
	var getting: bool = j.hud.lan.card == "getting"
	_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	var both: bool = h.hud.lan.in_match and j.hud.lan.in_match and not h.hud.is_start_menu_open() and not j.hud.is_start_menu_open()
	var tags: bool = h.hud.hub.model(0).net_tag == "YOU" and h.hud.hub.model(1).net_tag == "FRIEND" and j.hud.hub.model(1).net_tag == "YOU" and j.hud.hub.model(0).net_tag == "FRIEND"
	var agree: bool = h.link.lan.net.session != null and j.link.lan.net.session != null and h.link.lan.net.hs.matchKey == j.link.lan.net.hs.matchKey
	_frames([h, j], 200)
	var hs: NetSession = h.link.lan.net.session if h.link.lan != null and h.link.lan.net != null else null
	var checks: bool = hs != null and hs.checksMatched > 0 and hs.desync.is_empty()
	ok(getting and both and tags and agree and checks,
		"join: the press, getting ready, then the match on both PCs, menus gone, each PC's own fighter tagged YOU, and the two agree (%s %s %s %s %s; host %s)" % [getting, both, tags, agree, checks, str(_names(h))])
	await _done([h, j])


## A failure, on the card of the PC that meets it, with Legal's line.
func _failureRow(reason: String, opts: Dictionary) -> void:
	var pcs: Array = []
	var who: PC
	var code: String = ""
	if bool(opts.get("nobody", false)):
		_fresh()
		who = await _pc(JOIN_AT, false, opts)
		pcs = [who]
		_row(who.hud, "lan")
		_row(who.hud, "join")
		_frames(pcs, 10)
		_row(who.hud, "type")
		code = NetDiscovery.codeOf(NOBODY_AT)
		for c in code:
			var ev := InputEventKey.new()
			ev.pressed = true
			ev.unicode = c.unicode_at(0)
			who.hud._menu_input(ev)
		_row(who.hud, "slot3")
	elif not bool(opts.get("hostPort", true)):
		_fresh()
		who = await _pc(HOST_AT, true, opts)
		pcs = [who]
		_hostUp(who)
	else:
		var p: Array = await _join(opts)
		pcs = [p[0], p[1]]
		who = p[1]
		_row(who.hud, "game:" + String(p[2]))
	_frames(pcs, 400, func() -> bool: return who.hud.lan.card == "failed" and (reason != "world" or (pcs[0] as PC).hud.lan.card == "failed"))
	var line: String = UiLanFlow.word("fail_" + reason).replace("{code}", code)
	var shown: bool = who.hud.lan.card == "failed" and who.hud.lan.reason == reason and _words(who.hud).begins_with(line)
	var report: bool = who.hud._menu_rows().has("report") == UiLanFlow.SAVE_REASONS.has(reason)
	ok(shown and report, "failure %s: the card with Legal's line%s (%s)" % [reason, ", and Save a report" if UiLanFlow.SAVE_REASONS.has(reason) else "", str(_names(who))])
	if reason == "world":
		var h: PC = pcs[0]
		ok(h.hud.lan.card == "failed" and h.hud.lan.reason == "world", "failure world: the host's card too (%s)" % str(_names(h)))
		var lg: String = FileAccess.get_file_as_string(DIR.path_join("lan-log.txt"))
		var clean: bool = not lg.contains(NetDiscovery.codeOf(HOST_AT)) and not lg.contains(HOST_AT) and not lg.contains(JOIN_AT)
		ok(lg.contains("net_state failed world") and clean, "failure world: the LAN log in the saved folder (which the report zip carries) names it, and holds no code or address (RL-338)")
	await _done(pcs)


## Both in the match (the join rows' path, pressed through).
func _inMatch(hookH: Callable = Callable(), hookJ: Callable = Callable(), opts: Dictionary = {}) -> Array:
	var p: Array = await _join(opts)
	var h: PC = p[0]
	var j: PC = p[1]
	h.hook = hookH
	j.hook = hookJ
	_row(j.hud, "game:" + String(p[2]))
	_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	_row(j.hud, "start")
	_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	return [h, j]


## Many starts: the host's offer carries "startHeight", so both PCs start at it. The control: a joiner built without the
## number keeps the key and starts on the ground, and is refused with the two-worlds card.
func _startHeightRow() -> void:
	var mode: Dictionary = {"horde": false, "manyStarts": true, "startHeight": 60}
	for deaf in [false, true]:
		var p: Array = await _join({"mode": mode})
		var h: PC = p[0]
		var j: PC = p[1]
		if deaf:
			j.game.deafTo = "startHeight"
		_row(j.hud, "game:" + String(p[2]))
		_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
		_row(j.hud, "start")
		_frames([h, j], 400, func() -> bool: return (h.hud.lan.in_match and j.hud.lan.in_match) or (h.hud.lan.card == "failed" and j.hud.lan.card == "failed"))
		if not deaf:
			var high: float = h.game.host.S.startAir
			ok(h.hud.lan.in_match and j.hud.lan.in_match and high > 0.0 and j.game.host.S.startAir == high,
				"a start in the air: both PCs are in the match, at one height (%.0f and %.0f units)" % [high, j.game.host.S.startAir])
		else:
			ok(j.hud.lan.card == "failed" and j.hud.lan.reason == "world" and h.hud.lan.card == "failed" and h.hud.lan.reason == "world",
				"control: a joiner built without the height is refused, on both PCs, as two worlds (%s, %s)" % [j.hud.lan.reason, h.hud.lan.reason])
		await _done([h, j])


func _outOfStepRow() -> void:
	var p: Array = await _inMatch(Callable(), func(S: SimState, t: int) -> void:
		if t == 120:
			S.rng.a ^= 1)
	var h: PC = p[0]
	var j: PC = p[1]
	_frames([h, j], 900, func() -> bool: return h.hud.lan.card == "out" and j.hud.lan.card == "out")
	var cards: bool = h.hud.lan.card == "out" and j.hud.lan.card == "out" and h.hud.is_start_menu_open() and j.hud.is_start_menu_open()
	var saved: bool = h.hud.lan.saved and j.hud.lan.saved and _words(h.hud).contains("A report was saved.") and h.link.lan.desyncReport != ""
	ok(cards and saved, "out of step: the card on both PCs, saying a report was saved, and it was (%s %s)" % [cards, saved])
	await _done([h, j])


func _againRow(mode: Dictionary = ONE_ON_ONE) -> void:
	var p: Array = await _inMatch(_endHook(mode), _endHook(mode), {"mode": mode})
	var h: PC = p[0]
	var j: PC = p[1]
	var took: int = _frames([h, j], PILE_ON_END_FRAMES, func() -> bool: return SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S))
	var ended: bool = SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S) and _endedAs(h, mode) and _endedAs(j, mode)
	print("  (play again, %s: the match over on both %d frames after both were in it; %s)" % [_modeName(mode), took, _endWords(h)])
	h.hud.show_pause_menu(true)
	j.hud.show_pause_menu(true)
	h.hud.pause_menu_choose("again")
	_frames([h, j], 30)
	var card: bool = UiData.feature("rematch_card")   # with the three-choice card (UI) both lines read differently; with its switch on, the card's own words must show
	var mine: String = UiData.t("prompt.card_waiting") if card else UiLanFlow.word("wait_again")
	var theirs: String = UiData.t("prompt.card_friend_ready") if card else UiLanFlow.word("wants_again")
	var waiting: bool = h.hud.lan.over == "waiting" and str(h.hud.pause_menu_plan()["facts_lines"]).contains(mine)
	var wants: bool = j.hud.lan.over == "wants" and str(j.hud.pause_menu_plan()["facts_lines"]).contains(theirs)
	ok(ended and waiting and wants, "play again, %s: the match over on both; the PC that pressed waits for its friend, the other sees its friend wants to play again (%s %s %s)" % [_modeName(mode), ended, waiting, wants])
	var built0: int = h.game.starts + j.game.starts
	var old: Array = [h.link.lan.net, j.link.lan.net]
	j.hud.pause_menu_choose("again")
	var next := func() -> bool: return h.link.lan.net != old[0] and j.link.lan.net != old[1] and h.link.lan.net.session != null and j.link.lan.net.session != null
	_frames([h, j], 300, next)
	var again: bool = h.link.lan.rematches == 1 and j.link.lan.rematches == 1 and bool(next.call()) and h.link.lan.seed == j.link.lan.seed
	_frames([h, j], 5)
	var closed: bool = not h.hud.is_pause_menu_open() and not j.hud.is_pause_menu_open() and h.hud.lan.over == "" and j.hud.lan.over == "" and h.hud.lan.in_match and j.hud.lan.in_match
	ok(again and closed and h.game.starts + j.game.starts == built0 + 2,
		"play again, %s: both pressed, the next match built once on each PC and started on both, the card closed on both (%s %s, builds %d; pause %s %s, over '%s' '%s', in %s %s; host %s; joiner %s)" % [_modeName(mode), again, closed, h.game.starts + j.game.starts - built0,
		h.hud.is_pause_menu_open(), j.hud.is_pause_menu_open(), h.hud.lan.over, j.hud.lan.over, h.hud.lan.in_match, j.hud.lan.in_match, str(_names(h).slice(-6)), str(_names(j).slice(-6))])
	await _done([h, j])


## Held at the cards (Orb's LAN test of fdc0ed4d): the host on its own, its game held by the start menu from Host on. Its link opens
## (nothing listened on the port before, as no tick ran to open it), the waiting card shows, and the game runs no tick.
func _heldHostRow() -> void:
	_fresh()
	var h: PC = await _pc(HOST_AT, true, {"held": true})
	var pressed: bool = _hostUp(h)
	_frames([h], BUILD_FRAMES + 30)
	var l: NetLan = h.link.lan
	var open: bool = l != null and l.net != null and h.game.host.lan == l
	var waiting: bool = h.hud.lan.card == "waiting" and not h.states.is_empty() and String(h.states.back().state) == "host_waiting"
	ok(pressed and h.game.held and open and waiting and h.game.linkTicks == 0,
		"held host: Host pressed, the game held by its waiting card all along, and the link opens there with no tick run (%s, held %s, open %s, waiting %s, ticks %d; %s)" % [
		pressed, h.game.held, open, waiting, h.game.linkTicks, str(_names(h))])
	await _done([h])


## Both PCs held at their cards, as in the game: the joiner calls the held host and is answered (the host's card says its friend is here)
## with neither game ticking; after the warning's press both start, their cards close, their games run, and the two agree. Never "paused".
func _heldJoinRow() -> void:
	var p: Array = await _join({"held": true})
	var h: PC = p[0]
	var j: PC = p[1]
	var code: String = p[2]
	var listed: bool = j.hud._menu_rows().has("game:" + code)
	_row(j.hud, "game:" + code)
	_frames([h, j], 240, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP or _names(j).has("failed"))
	var answered: bool = j.hud._menu_page == UiMenu.PAGE_SETUP and _names(h).has("host_ready") and not _names(j).has("failed")
	var still: bool = h.game.held and j.game.held and h.game.linkTicks == 0 and j.game.linkTicks == 0
	_row(j.hud, "start")
	_frames([h, j], 240, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match and not h.game.held and not j.game.held)
	var hn: Array = _names(h)
	var jn: Array = _names(j)
	var started: bool = _inOrder(hn, ["host_waiting", "host_ready", "starting"]) and _inOrder(jn, ["join_calling", "join_warning", "starting"]) and not hn.has("paused_by_friend") and not jn.has("paused_by_friend")
	var running: bool = h.hud.lan.in_match and j.hud.lan.in_match and not h.hud.is_start_menu_open() and not j.hud.is_start_menu_open() and not h.game.held and not j.game.held
	_frames([h, j], 200)
	var hs: NetSession = h.link.lan.net.session if h.link.lan != null and h.link.lan.net != null else null
	var agree: bool = hs != null and hs.checksMatched > 0 and hs.desync.is_empty() and h.game.linkTicks > 0 and j.game.linkTicks > 0
	ok(listed and answered and still and started and running and agree,
		"held join: both games held at their cards; the joiner reaches the host (its card says its friend is here) with no tick on either, then both start, their cards close, the games run and agree, never paused (%s %s %s %s %s %s; ticks %d and %d; host %s; joiner %s)" % [
		listed, answered, still, started, running, agree, h.game.linkTicks, j.game.linkTicks, str(hn), str(jn)])
	await _done([h, j])


## Play again on both held match-over cards (the pause menu holds the sim): the next match starts on both and the cards close. control:
## NetLan.quietBefore off from the match-over card on (a one-on-one, so the control fails for its own reason in Orb's state too).
func _heldAgainRow(control: bool = false, mode: Dictionary = ONE_ON_ONE) -> void:
	var p: Array = await _inMatch(_endHook(mode), _endHook(mode), {"held": true, "mode": mode})
	var h: PC = p[0]
	var j: PC = p[1]
	var took: int = _frames([h, j], PILE_ON_END_FRAMES, func() -> bool: return SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S))
	var ended: bool = SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S) and _endedAs(h, mode) and _endedAs(j, mode)
	print("  (held play again, %s: the match over on both %d frames after both were in it; %s)" % [_modeName(mode), took, _endWords(h)])
	h.hud.show_pause_menu(true)
	j.hud.show_pause_menu(true)
	if control:
		NetLan.quietBefore = false
	var held: bool = h.game.held and j.game.held
	var from: Array = [h.states.size(), j.states.size()]
	h.hud.pause_menu_choose("again")
	_frames([h, j], 30)
	j.hud.pause_menu_choose("again")
	var old: Array = [h.link.lan.net, j.link.lan.net]
	_frames([h, j], 300, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match and not h.hud.is_pause_menu_open() and not j.hud.is_pause_menu_open() and not h.game.held and not j.game.held)
	NetLan.quietBefore = true
	var again: bool = h.link.lan.rematches == 1 and j.link.lan.rematches == 1 and h.link.lan.net != old[0] and j.link.lan.net != old[1] and h.link.lan.net.session != null and j.link.lan.net.session != null
	var closed: bool = not h.hud.is_pause_menu_open() and not j.hud.is_pause_menu_open() and h.hud.lan.over == "" and j.hud.lan.over == "" and not h.game.held and not j.game.held
	var t0: Array = [h.game.linkTicks, j.game.linkTicks]
	_frames([h, j], 60)
	var runs: bool = h.game.linkTicks > int(t0[0]) and j.game.linkTicks > int(t0[1]) and h.link.lan.net.session.frame > 0 and j.link.lan.net.session.frame > 0
	var quiet: bool = not _names(h).slice(int(from[0])).has("paused_by_friend") and not _names(j).slice(int(from[1])).has("paused_by_friend")
	ok(ended and held and again and closed and runs and quiet,
		"held play again, %s: both match-over cards hold the game; both press, the next match starts on both, the cards close and the games run, never paused (%s %s %s %s %s %s; host %s; joiner %s)" % [
		_modeName(mode), ended, held, again, closed, runs, quiet, str(_names(h).slice(int(from[0]))), str(_names(j).slice(int(from[1])))])
	await _done([h, j])


## Play again pressed by the joiner first, the next match `hostFrames` to build on the host, with no frame in it, and `joinerFrames` on the joiner: the next match starts
## on both and both cards close. On 09f9b7992, where the host's took longer, the joiner's card said no answer on the first frame of the rematch's link.
func _joinerFirstRow(hostFrames: int, joinerFrames: int = BUILD_FRAMES) -> void:
	var p: Array = await _inMatch(_endHook(ONE_ON_ONE), _endHook(ONE_ON_ONE), {"held": true, "mode": ONE_ON_ONE})
	var h: PC = p[0]
	var j: PC = p[1]
	_frames([h, j], PILE_ON_END_FRAMES, func() -> bool: return SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S))
	var ended: bool = SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S)
	h.hud.show_pause_menu(true)
	j.hud.show_pause_menu(true)
	h.game.buildFrames = hostFrames
	h.game.oneStep = true
	j.game.buildFrames = joinerFrames
	var from: int = j.states.size()
	var old: Array = [h.link.lan.net, j.link.lan.net]
	var built0: int = h.game.starts + j.game.starts
	j.hud.pause_menu_choose("again")
	_frames([h, j], 30)
	h.hud.pause_menu_choose("again")
	var next := func() -> bool: return h.link.lan.net != old[0] and j.link.lan.net != old[1] and h.link.lan.net.session != null and j.link.lan.net.session != null
	var took: int = _frames([h, j], maxi(hostFrames, joinerFrames) + 400, func() -> bool: return bool(next.call()) or _names(j).slice(from).has("failed"))
	var answered: bool = not _names(j).slice(from).has("failed")
	var started: bool = bool(next.call()) and h.link.lan.rematches == 1 and j.link.lan.rematches == 1 and h.link.lan.seed == j.link.lan.seed and h.game.starts + j.game.starts == built0 + 2
	_frames([h, j], 200)
	var closed: bool = not h.hud.is_pause_menu_open() and not j.hud.is_pause_menu_open() and h.hud.lan.over == "" and j.hud.lan.over == "" and not h.game.held and not j.game.held
	var agree: bool = started and h.link.lan.net.session.checksMatched > 0 and h.link.lan.net.session.desync.is_empty() and h.hud.lan.in_match and j.hud.lan.in_match
	ok(ended and took >= maxi(hostFrames, joinerFrames) and answered and started and agree and closed,
		"play again, the joiner first, the next match %d frames to build on the host and %d on the joiner: no card fails, the next match starts on both and agrees, and both cards close (%s %s %s %s %s, after %d frames; joiner %s)" % [
		hostFrames, joinerFrames, ended, answered, started, agree, closed, took, str(_names(j).slice(from))])
	await _done([h, j])


## Play again with a fighter pick and the same start, through the link UI is given (NetLanLink). The friend takes the host's fighter and the host asks for the same start: the next match is
## built once on each PC (both choices are there before either builds), on the same seed, with the two swapped, and both links say so.
func _freshLinkRow(mode: Dictionary) -> void:
	var p: Array = await _inMatch(_endHook(mode), _endHook(mode), {"held": true, "mode": mode})
	var h: PC = p[0]
	var j: PC = p[1]
	_frames([h, j], PILE_ON_END_FRAMES, func() -> bool: return SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S))
	var ended: bool = SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S) and _endedAs(h, mode) and _endedAs(j, mode)
	var was: Array = h.link.fighters()
	var seed0: int = h.link.lan.seed
	var built0: int = h.game.starts + j.game.starts
	var old: Array = [h.link.lan.net, j.link.lan.net]
	var from: Array = [h.states.size(), j.states.size()]
	j.link.set_fighter(str(was[0]))
	h.link.set_ground("fresh")
	_frames([h, j], 30)
	var card: bool = h.link.friend_fighter() == was[0] and j.link.ground() == "fresh" and not h.link.friend_ready() and not j.link.friend_ready() and h.link.lan.rematches == 0
	j.link.play_again()
	_frames([h, j], 30)
	card = card and h.link.friend_ready() and not j.link.friend_ready()
	h.link.play_again()
	_frames([h, j], 400, func() -> bool: return h.link.lan.net != old[0] and j.link.lan.net != old[1] and h.link.lan.net.session != null and j.link.lan.net.session != null)
	_frames([h, j], 200)
	var on: bool = h.link.lan.rematches == 1 and j.link.lan.rematches == 1 and h.link.lan.net != old[0] and j.link.lan.net != old[1] and h.link.lan.net.session != null and j.link.lan.net.session != null
	var swap: bool = h.link.fighters() == [was[1], was[0]] and j.link.fighters() == h.link.fighters() and h.link.swapped() and j.link.swapped()
	var once: bool = h.game.starts + j.game.starts == built0 + 2 and h.link.lan.seed == seed0 and j.link.lan.seed == seed0
	var played: bool = on and str(h.game.host.S.fighters[0].id) == str(was[1]) and str(j.game.host.S.fighters[0].id) == str(was[1]) \
		and h.link.lan.net.session.checksMatched > 0 and h.link.lan.net.session.desync.is_empty() and j.link.lan.net.session.desync.is_empty()
	var told: bool = h.states.slice(int(from[0])).any(func(x) -> bool: return x.state == "starting" and x.get("swapped") == true) \
		and j.states.slice(int(from[1])).any(func(x) -> bool: return x.state == "starting" and x.get("swapped") == true)
	ok(ended and was.size() == 2 and card and told and on and swap and once and played,
		"the match-over card through the link, %s: each reads the other's choice before pressing, the next match is built once on each PC on the same seed with the two swapped, both are told as it starts, and they agree (%s %s %s %s %s %s %s; %s then %s)" % [
		_modeName(mode), ended, card, told, on, swap, once, played, str(was), str(h.link.fighters())])
	await _done([h, j])


## The Play again rows' end, a hook on both PCs' sessions (called after every run of a tick, re-runs too, so both PCs play the same end).
## A one-on-one: a K.O. at tick 100. A Pile-On: the run's own end, as Orb and Orb 2 reach it. From tick 100 both players are on their last legs
## (no body left) and press nothing, and the pack's next blow that lands unguarded on each puts him down (DirHorde._down, horde.json
## down.onLastBlow); with both down the run is over ("down"). Nothing ends it but the sim. (A K.O. never ends a Pile-On: SimCore.ended.)
static func _endHook(mode: Dictionary) -> Callable:
	if bool(mode.get("horde", false)):
		return func(S: SimState, t: int) -> void:
			if t >= 100 and S.hordeOn and S.horde.over == 0:
				for s in range(SimHorde.seats):
					if S.fighters[s].hd.phase != 7:
						S.fighters[s].hp = 0.0
	return func(S: SimState, t: int) -> void:
		if t == 100 and S.stage == null and S.game.ko == null:
			SimDamage.ko(S, S.fighters[1], S.fighters[0])


## Whether this PC's match is the mode the row named and ended as that mode ends: a Pile-On with both players down, or a one-on-one's K.O.
static func _endedAs(pc: PC, mode: Dictionary) -> bool:
	var S: SimState = pc.game.host.S
	if bool(mode.get("horde", false)):
		return S.hordeOn and S.horde.over == 2 and S.fighters[0].hd.phase == 7 and S.fighters[1].hd.phase == 7
	return not S.hordeOn and S.game.ko != null


static func _endWords(pc: PC) -> String:
	var S: SimState = pc.game.host.S
	if S.hordeOn:
		return "a Pile-On, its run over: %d (2: both players down), %d pack blows landed on the players" % [S.horde.over, S.fighters[0].hd.taken + S.fighters[1].hd.taken]
	return "a one-on-one, %s" % ("its K.O." if S.game.ko != null else "no K.O.")


static func _modeName(mode: Dictionary) -> String:
	return "Pile-On" if bool(mode.get("horde", false)) else "one-on-one"


## A match of two held PCs whose end the late PC's player can turn: [the early PC, the late one]. From tick `T` (past every input the late PC has sent) the match is over
## unless the late PC's player holds right on that tick (undone), or only if he does (missed). A rule of the tick's own input, as a dodge is, so the PC without it guesses.
func _corrected(hostLate: bool, mode: Dictionary, missed: bool) -> Array:
	var p: Array = await _inMatch(Callable(), Callable(), {"held": true, "mode": mode})
	var early: PC = p[1] if hostLate else p[0]
	var late: PC = p[0] if hostLate else p[1]
	var who: int = 0 if hostLate else 1
	_frames(p, 30)
	for pc in p:
		var f: Array = UiSimBridge.fighters(pc.game.host.S)
		pc.hud.setup(f[0], f[1])
		pc.game.host.S.out.fx.clear()
		pc.shown = true
	_frames(p, 30)
	var sl: NetSession = late.link.lan.net.session
	var T: int = sl.frame + sl.delay + 2
	for pc in p:
		var usedIn: Array = pc.link.lan.net.session.used   # (not the session: its own hook would keep it alive)
		pc.link.lan.net.session.perturb = func(S: SimState, t: int) -> void:
			if t == T and ((SimIntent.unpack(int(usedIn[who][t])).mx > 0.5) == missed):
				_end(S)
	return [early, late]


## The match is over: a K.O., or in a Pile-On the run's end with both players down.
static func _end(S: SimState) -> void:
	if S.hordeOn:
		if S.horde.over == 0:
			S.fighters[0].hd.phase = 7
			S.fighters[1].hd.phase = 7
			DirHorde._end(S, 2)
	elif S.game.ko == null:
		SimDamage.ko(S, S.fighters[1], S.fighters[0])


## An end the early PC played on a guess, undone by the late PC's press: the card, the Play again on it, and the real end after it.
func _undoneRow(hostLate: bool, mode: Dictionary = ONE_ON_ONE) -> void:
	var p: Array = await _corrected(hostLate, mode, false)
	var early: PC = p[0]
	var late: PC = p[1]
	var name: String = "%s, %s's card" % ["Pile-On" if mode.get("horde", false) else "one-on-one", "the joiner" if hostLate else "the host"]
	# The late PC runs no frame: the early one plays on without it, its match ends, and it waits.
	var took: int = _frames([early], 400, func() -> bool: return early.hud.is_pause_menu_open())
	var wrong: bool = SimCore.ended(early.game.host.S) and not SimCore.ended(late.game.host.S) and early.ends == 1 and early.hud.is_pause_menu_open() and early.game.held and took > 180
	early.hud.pause_menu_choose("again")
	_frames([early], 10)
	var waits: bool = early.hud.lan.over == "waiting" and early.link.lan.wantAgain
	late.press.mx = 1.0
	_frames([early, late], 30)
	var closed: bool = not SimCore.ended(early.game.host.S) and not SimCore.ended(late.game.host.S) and not early.hud.is_pause_menu_open() and not early.game.held and not early.hud.hub.match_over
	var forgot: bool = early.hud.lan.over == "" and not early.link.lan.wantAgain and late.link.lan.net.hs.theirAgain < 0 and late.hud.lan.over == ""
	var t0: Array = [early.link.lan.net.session.frame, late.link.lan.net.session.frame]
	_frames([early, late], 240)   # past the card's 3 seconds
	var runs: bool = early.link.lan.net.session.frame > int(t0[0]) + 180 and late.link.lan.net.session.frame > int(t0[1]) + 180 and not early.hud.is_pause_menu_open() and not late.hud.is_pause_menu_open() and late.ends == 0
	ok(wrong and waits, "corrected end, %s: the result card comes up on a guess %d frames on, holds the game, and Play again pressed on it waits (%s %s)" % [name, took, wrong, waits])
	ok(closed and forgot and runs, "corrected end, %s: the late press undoes the end; the card closes by itself, the press goes with it, the friend never heard of it, and the game runs on both (%s %s %s; its states %s)" % [name, closed, forgot, runs, str(_names(early).slice(-6))])
	var at: int = maxi(early.link.lan.net.session.frame, late.link.lan.net.session.frame) + 10
	for pc in [early, late]:
		pc.link.lan.net.session.perturb = func(S: SimState, t: int) -> void:
			if t == at:
				_end(S)
	_frames([early, late], 400, func() -> bool: return early.hud.is_pause_menu_open() and late.hud.is_pause_menu_open())
	var both: bool = SimCore.ended(early.game.host.S) and SimCore.ended(late.game.host.S) and early.hud.is_pause_menu_open() and late.hud.is_pause_menu_open() and early.hud.lan.over == ""
	late.hud.pause_menu_choose("again")
	_frames([early, late], 60)
	var alone: bool = early.link.lan.rematches == 0 and late.link.lan.rematches == 0 and early.hud.lan.over == "wants" and late.hud.lan.over == "waiting"
	early.hud.pause_menu_choose("again")
	_frames([early, late], 300, func() -> bool: return early.hud.lan.in_match and late.hud.lan.in_match and not early.hud.is_pause_menu_open() and not late.hud.is_pause_menu_open() and not early.game.held and not late.game.held)
	_frames([early, late], 150)   # past the next match's first checkpoint
	var next: bool = early.link.lan.rematches == 1 and late.link.lan.rematches == 1 and early.link.lan.net.session != null and late.link.lan.net.session != null and early.link.lan.net.session.checksMatched > 0 and early.link.lan.net.session.desync.is_empty()
	ok(both and alone and next, "corrected end, %s: at the real end both cards come up, the friend's Play again alone starts nothing, and both start the next match, which agrees (%s %s %s; rematches %d and %d)" % [name, both, alone, next, early.link.lan.rematches, late.link.lan.rematches])
	await _done([early, late])


## An end only the corrected run has: the early PC's game is told of none, and its result card comes up all the same, as the late PC's does.
func _missedRow(hostLate: bool, mode: Dictionary = ONE_ON_ONE) -> void:
	var p: Array = await _corrected(hostLate, mode, true)
	var early: PC = p[0]
	var late: PC = p[1]
	var name: String = "%s, %s's card" % ["Pile-On" if mode.get("horde", false) else "one-on-one", "the joiner" if hostLate else "the host"]
	_frames([early], 20)
	var guessed: bool = not SimCore.ended(early.game.host.S)
	late.press.mx = 1.0
	_frames([early, late], 400, func() -> bool: return early.hud.is_pause_menu_open() and late.hud.is_pause_menu_open())
	var cards: bool = SimCore.ended(early.game.host.S) and SimCore.ended(late.game.host.S) and early.hud.is_pause_menu_open() and late.hud.is_pause_menu_open() and early.game.held
	var said: bool = early.hud._over_win_line() != "" and early.hud._over_win_line() == late.hud._over_win_line()
	ok(guessed and cards and early.ends == 0 and late.ends == 1 and said, "missed end, %s: the end is only in the corrected run, its game is told of none, and its result card comes up with the friend's line all the same (%s %s; told %d and %d; '%s' and '%s')" % [name, guessed, cards, early.ends, late.ends, early.hud._over_win_line(), late.hud._over_win_line()])
	await _done([early, late])


## Whether `want` appears in `got` in that order (others may come between).
func _inOrder(got: Array, want: Array) -> bool:
	var k: int = 0
	for s in got:
		if k < want.size() and s == want[k]:
			k += 1
	return k == want.size()


## The build's progress on both cards (Orb's LAN test of d0e047ef): the host's own build on its waiting card, the joiner's on its building
## card, and the joiner's, said once a second, on the host's "friend is here" card; the 100 at the end clears it; the match starts as before.
func _progressRow() -> void:
	_fresh()
	var h: PC = await _pc(HOST_AT, true, {"progress": true})
	var j: PC = await _pc(JOIN_AT, false, {"progress": true})
	_hostUp(h)
	_frames([h, j], PROGRESS_FRAMES + 30)   # the host's own build, behind its waiting card (the joiner calls once it's built: before, it would give up)
	_row(j.hud, "lan")
	_row(j.hud, "join")
	var code: String = NetDiscovery.codeOf(HOST_AT)
	_frames([h, j], 180, func() -> bool: return j.hud._menu_rows().has("game:" + code))
	_row(j.hud, "game:" + code)
	_frames([h, j], PROGRESS_FRAMES + 120, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	_frames([h, j], 30)   # the joiner's last "building" (its 100) on its way to the host
	var own: Array = h.states.filter(func(x): return String(x.state) == "host_waiting" and x.has("progress")).map(func(x): return int(x.progress))
	var jb: Array = j.states.filter(func(x): return String(x.state) == "join_building" and x.has("progress")).map(func(x): return int(x.progress))
	var hb: Array = h.states.filter(func(x): return String(x.state) == "host_ready" and x.has("building")).map(func(x): return int(x.building))
	var rising: bool = jb.size() >= 3 and jb == _sorted(jb) and int(jb.back()) >= 80
	var told: bool = hb.size() >= 3 and hb == _sorted(hb) and int(hb.back()) >= 60
	var cleared: bool = h.states.size() > 0 and String(h.states.back().state) == "host_ready" and not h.states.back().has("building")
	ok(own.size() >= 3 and rising and told and cleared,
		"build progress: the host's own build on its waiting state %s; the joiner's rising on its building state %s; the joiner's on the host's friend-is-here state, once a second %s, and gone once built (%s)" % [str(own), str(jb), str(hb), cleared])
	_row(j.hud, "start")
	_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	ok(h.hud.lan.in_match and j.hud.lan.in_match, "build progress: then the match starts on both PCs, as before (%s %s)" % [h.hud.lan.in_match, j.hud.lan.in_match])
	await _done([h, j])


static func _sorted(a: Array) -> Array:
	var b: Array = a.duplicate()
	b.sort()
	return b


## Back pressed in the middle of a load, without the menu's own cancel (the link's guard alone). The host's build dropped: no tick goes through the link and its Host is over. The joiner's,
## with the two connected: the same there, and the host is told at once instead of waiting on "getting ready".
func _dropRows() -> void:
	_fresh()
	var h: PC = await _pc(HOST_AT, true, {})
	_hostUp(h)
	_frames([h], BUILD_FRAMES / 2)
	var mid: bool = h.game.left > 0 and h.game.starts == 1
	h.game.drop_load()
	_frames([h], BUILD_FRAMES + 30)
	var off: bool = h.link.lan == null and h.game.host.lan == null and h.game.linkTicks == 0 and not h.hud.lan.in_match and not _names(h).is_empty() and String(_names(h).back()) == "off"
	ok(mid and off, "dropped build, host: Back in the middle of the load hands nothing to the link, which ends its Host (%s %s; ticks %d; %s)" % [mid, off, h.game.linkTicks, str(_names(h).slice(-3))])
	await _done([h])
	var p: Array = await _join()
	h = p[0]
	var j: PC = p[1]
	_row(j.hud, "game:" + String(p[2]))
	_frames([h, j], 200, func() -> bool: return j.game.left > 0)
	_frames([h, j], BUILD_FRAMES / 2)
	mid = j.game.left > 0 and j.link.lan != null and j.link.lan.net != null and h.game.host.lan != null
	j.game.drop_load()
	_frames([h, j], 240, func() -> bool: return h.hud.lan.card == "failed")
	_frames([h, j], BUILD_FRAMES)
	off = j.link.lan == null and j.game.host.lan == null and j.game.linkTicks == 0 and not j.hud.lan.in_match
	var told: bool = h.hud.lan.card == "failed" and h.hud.lan.reason == "lost" and not h.hud.lan.in_match and h.link.lan != null and h.link.lan.net.session == null
	ok(mid and off and told, "dropped build, joiner: Back in the middle of its build starts no match, and the host's card fails \"lost\" instead of waiting (%s %s %s; host card %s %s; host %s; joiner %s)" % [
		mid, off, told, h.hud.lan.card, h.hud.lan.reason, str(_names(h).slice(-3)), str(_names(j).slice(-3))])
	await _done([h, j])


## The friend's PC goes quiet (no goodbye, the link still open) while this PC waits on its match-over card for Play again. With cardDrop on it is gone within
## half a minute and the card stops waiting. Off (the control), the card still waits. Then the friend's PC runs again: it has been told goodbye, so its card
## offers no Play again (without the goodbye it hears this PC's ordinary packets and still offers it).
func _silentCardRow() -> void:
	var was = UiData._feature_override.get("lan_card_drop")
	for c in [[true, NetLan.CARD_DROP_MS], [false, NetLan.CARD_DROP_MS], [true, 20000.0]]:   # the third: the control, at the old 20 s
		var on: bool = bool(c[0])
		UiData.set_feature("lan_card_drop", on)   # UI's switch, which its HUD hands on each frame
		var p: Array = await _inMatch(_endHook(ONE_ON_ONE), _endHook(ONE_ON_ONE), {"held": true, "mode": ONE_ON_ONE})
		var h: PC = p[0]
		var j: PC = p[1]
		_frames([h, j], PILE_ON_END_FRAMES, func() -> bool: return SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S))
		h.link.lan.cardDrop = on
		h.link.lan.cardDropMs = float(c[1])
		h.hud.show_pause_menu(true)
		j.hud.show_pause_menu(true)
		_frames([h, j], 120)
		h.hud.pause_menu_choose("again")
		_frames([h, j], 30)
		_frames([h], 600)    # 10 s of nothing from the friend: not yet
		var early: bool = h.hud.lan.gone
		_frames([h], 1200)   # 30 s
		var waiting_words: String = str(h.hud.pause_menu_plan()["facts_lines"])
		var waiting_menu: bool = h.hud._pm_ids().has("menu")
		_frames([h], 1800)   # 60 s: a friend who pressed Play again second may still be building the next match
		var at_sixty: bool = h.hud.lan.gone
		if float(c[1]) < 60000.0:
			ok(at_sixty, "silent at the card, control: at the old 20 s a friend silent for 60 s is dropped")
			await _done([h, j])
			continue
		if on:
			ok(not at_sixty and waiting_menu and waiting_words.contains("Still waiting for your friend"), "silent at the card: not dropped at 60 s after Play again, the card says it is still waiting and Main menu stays (%s %s; %s)" % [at_sixty, waiting_menu, waiting_words])
		_frames([h], 3900)   # 125 s
		var words: String = str(h.hud.pause_menu_plan()["facts_lines"])
		if on:
			ok(h.game.held and not early and h.hud.lan.gone and words.contains("start a new game") and not words.contains("press Play again") and not h.hud._pm_ids().has("again"),
				"silent at the card: not after 10 s, gone by 125 s, and the card stops waiting (%s %s; %s)" % [early, h.hud.lan.gone, words])
			_frames([h, j], 120)   # the friend's PC runs again
			ok(j.hud.lan.over == "left" and not j.hud._pm_ids().has("again") and h.link.lan.rematches == 0 and j.link.lan.rematches == 0,
				"silent at the card, and back: the friend was told goodbye, its card offers no Play again, and no match starts (over '%s', again %s, rematches %d and %d)" % [j.hud.lan.over, j.hud._pm_ids().has("again"), h.link.lan.rematches, j.link.lan.rematches])
		else:
			ok(h.game.held and not h.hud.lan.gone and h.hud.lan.over == "waiting", "silent at the card, switch off: 125 s on, Play again still waits for a friend who isn't there (%s '%s')" % [h.hud.lan.gone, h.hud.lan.over])
		await _done([h, j])
	UiData.set_feature("lan_card_drop", was)


## The link lost before the match (Orb's LAN test of d0e047ef: ENet dropped the joiner during a big planet's last frame, and both cards said
## "getting ready" for ever). The joiner has pressed I understand; both links close. Each PC's card fails, "lost", and neither waits on.
func _lostRow() -> void:
	var p: Array = await _join()
	var h: PC = p[0]
	var j: PC = p[1]
	_row(j.hud, "game:" + String(p[2]))
	_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	(h.tr as Cut).cut = true
	(j.tr as Cut).cut = true
	_row(j.hud, "start")
	_frames([h, j], 120, func() -> bool: return h.hud.lan.card == "failed" and j.hud.lan.card == "failed")
	var both: bool = h.hud.lan.card == "failed" and j.hud.lan.card == "failed" and h.hud.lan.reason == "lost" and j.hud.lan.reason == "lost"
	var none: bool = not h.hud.lan.in_match and not j.hud.lan.in_match and h.link.lan.net.session == null and j.link.lan.net.session == null
	ok(both and none, "lost: a link that closes before the match fails the card on both PCs, \"lost\", and no match starts (%s %s; cards %s %s, reasons %s %s; host %s; joiner %s)" % [both, none,
		h.hud.lan.card, j.hud.lan.card, h.hud.lan.reason, j.hud.lan.reason, str(_names(h).slice(-3)), str(_names(j).slice(-3))])
	await _done([h, j])


## The friend leaves a match that is over: with endQuiet on, the banners only say they've gone. Off (the control), the second says the computer plays its fighter.
func _goneAfterEndRow() -> void:
	var was = UiData._feature_override.get("lan_gone_after_end")
	var heard: Dictionary = {}
	for quiet in [true, false]:
		UiData.set_feature("lan_gone_after_end", quiet)   # UI's switch, which its HUD hands on each frame
		var p: Array = await _inMatch(_endHook(ONE_ON_ONE), _endHook(ONE_ON_ONE), {"mode": ONE_ON_ONE})
		var h: PC = p[0]
		var j: PC = p[1]
		_frames([h, j], PILE_ON_END_FRAMES, func() -> bool: return SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S))
		h.link.lan.endQuiet = quiet
		j.link.leave()
		var said: Dictionary = {}
		var hear := func() -> bool:
			for e in h.game.host.S.out.fx:
				if str(e.type) == "banner" and (str(e.text).begins_with("THE OTHER PC") or str(e.text).begins_with("THE COMPUTER PLAYS") or str(e.text).begins_with("YOU PLAY ON")):
					said[str(e.text)] = true
			return false
		_frames([h, j], 600, hear)
		heard[quiet] = said.keys()
		await _done([h, j])
	UiData.set_feature("lan_gone_after_end", was)
	ok(heard[true] == ["THE OTHER PC HAS GONE"] and (heard[false] as Array).has("THE COMPUTER PLAYS ITS FIGHTER"), "gone after the end: the banners only say they've gone (%s); off, they say the computer plays on (%s)" % [str(heard[true]), str(heard[false])])


## Each player's aura over the network (NP-02): sent in the hello, the friend's cleaned on arrival, never in the match key or a hash.
## Two looks that differ arrive whole on the other PC, and the match agrees as ever; a hello that carries garbage arrives as the
## fighter's own ({}), and one with an unknown colour as the pattern's own; the match starts either way (a look is never compared).
func _auraRow() -> void:
	var cs: Array = UiAura.colours()
	var mineH: Dictionary = {"pattern": "blue_jump_sparks", "colour": str(cs[0]) if not cs.is_empty() else ""}
	var mineJ: Dictionary = {"pattern": "black_plasma_waves", "colour": ""}
	var rows: Array = [["", mineH, mineJ], ["aura", {}, mineJ], ["aura_colour", {"pattern": "blue_jump_sparks", "colour": ""}, mineJ]]
	for r in rows:
		var opts: Dictionary = {} if String(r[0]) == "" else {"tamper": String(r[0])}
		_fresh()
		var h: PC = await _pc(HOST_AT, true, opts)
		var j: PC = await _pc(JOIN_AT, false, opts)
		h.game.aura = mineH
		j.game.aura = mineJ
		_hostUp(h)
		_frames([h, j], BUILD_FRAMES + 5)
		_row(j.hud, "lan")
		_row(j.hud, "join")
		var code: String = NetDiscovery.codeOf(HOST_AT)
		_frames([h, j], 180, func() -> bool: return j.hud._menu_rows().has("game:" + code))
		_row(j.hud, "game:" + code)
		_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
		_row(j.hud, "start")
		_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
		var atJ = j.link.lan.peerAura()
		var atH = h.link.lan.peerAura()
		var keys: bool = h.link.lan.net.hs.matchKey == j.link.lan.net.hs.matchKey and not h.link.lan.net.hs.matchKey.contains("pattern") and not h.link.lan.net.hs.matchKey.contains("aura")
		var want: Dictionary = r[1]
		ok(h.hud.lan.in_match and j.hud.lan.in_match and atJ == want and atH == mineJ and keys,
			"aura%s: the friend's look arrives %s on each PC and the match starts and agrees as ever; no look in the match key (joiner sees %s, host sees %s; in match %s %s; keys %s)" % [
			"" if String(r[0]) == "" else " (" + String(r[0]) + " on the wire)", "whole" if String(r[0]) == "" else "cleaned", JSON.stringify(atJ), JSON.stringify(atH),
			h.hud.lan.in_match, j.hud.lan.in_match, keys])
		await _done([h, j])


## The host's wave count (rulings-2026-12-20 section 4, the setup's "waves"): the joiner builds the host's count, its warning card says it,
## and the two match keys hold it; an offer whose count is past the most a host can set (99) is refused ("files", "the waves").
func _wavesRow() -> void:
	var p: Array = await _join({"mode": {"waves": 3, "horde": true}})
	var h: PC = p[0]
	var j: PC = p[1]
	_row(j.hud, "game:" + String(p[2]))
	_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	var shown: bool = int(j.link.lan._matchInfo().get("waves", -1)) == 3 and int(j.hud.lan.match_info.get("waves", -1)) == 3
	_row(j.hud, "start")
	_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	var built: bool = int(j.game.host.setup_used.get("waves", -1)) == 3 and int(h.game.host.setup_used.get("waves", -1)) == 3
	var keyed: bool = h.link.lan.net.hs.matchKey == j.link.lan.net.hs.matchKey and h.link.lan.net.hs.matchKey.contains("\"waves\":3")
	ok(shown and built and keyed and h.hud.lan.in_match and j.hud.lan.in_match,
		"waves: the joiner builds the host's 3, its warning card says so, and both match keys hold it (%s %s %s; in match %s %s)" % [shown, built, keyed, h.hud.lan.in_match, j.hud.lan.in_match])
	await _done([h, j])
	var q: Array = await _join({"mode": {"waves": 3}, "tamper": "waves"})
	var h2: PC = q[0]
	var j2: PC = q[1]
	_row(j2.hud, "game:" + String(q[2]))
	_frames([h2, j2], 200, func() -> bool: return j2.hud.lan.card == "failed")
	var refused: bool = j2.hud.lan.card == "failed" and j2.hud.lan.reason == "files" and j2.link.lan.net.hs.offerWhy == "the waves" and not j2.hud.lan.in_match
	ok(refused, "waves: an offer of 99 waves is refused before anything is built (card %s, reason %s, why \"%s\")" % [j2.hud.lan.card, j2.hud.lan.reason, j2.link.lan.net.hs.offerWhy])
	await _done([h2, j2])


## The planet's dials (setup.dialCities, dialClimate, dialWater; data/biomes/dials.json): the joiner takes a step the data holds as the host sent
## it, and both match keys hold it; an offer with a step past the table is refused with the card a player already gets for a bad offer ("files",
## "the planet's dials"), before anything is built. (The row's arena has no planet: what a step does to a planet is not this check's.)
func _dialRow() -> void:
	var p: Array = await _join({"mode": {"dialClimate": -2}})
	var h: PC = p[0]
	var j: PC = p[1]
	_row(j.hud, "game:" + String(p[2]))
	_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	_row(j.hud, "start")
	_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	var built: bool = int(j.game.host.setup_used.get("dialClimate", 9)) == -2
	var keyed: bool = h.link.lan.net.hs.matchKey == j.link.lan.net.hs.matchKey and h.link.lan.net.hs.matchKey.contains("\"dialClimate\":-2")
	ok(built and keyed and h.hud.lan.in_match and j.hud.lan.in_match,
		"dials: the joiner takes the host's step and both match keys hold it (%s %s; in match %s %s)" % [built, keyed, h.hud.lan.in_match, j.hud.lan.in_match])
	await _done([h, j])
	var q: Array = await _join({"mode": {"dialClimate": -2}, "tamper": "dial"})
	var h2: PC = q[0]
	var j2: PC = q[1]
	_row(j2.hud, "game:" + String(q[2]))
	_frames([h2, j2], 200, func() -> bool: return j2.hud.lan.card == "failed")
	var refused: bool = j2.hud.lan.card == "failed" and j2.hud.lan.reason == "files" and j2.link.lan.net.hs.offerWhy == "the planet's dials" and not j2.hud.lan.in_match and not h2.hud.lan.in_match
	ok(refused, "dials: an offer with a step past the data's table is refused before anything is built (card %s, reason %s, why \"%s\")" % [j2.hud.lan.card, j2.hud.lan.reason, j2.link.lan.net.hs.offerWhy])
	await _done([h2, j2])


## The host's picked ground (docs/ui/pick-your-ground.md): setup.arena names the ring and "startKind" the word for the joiner's warning card. The
## joiner builds the host's ring and its card says the kind. A ring of no shape or a kind the game doesn't have is refused before anything is
## built, and a ring lost on the way is refused by the match key: none of them reaches a match that would fall out of step.
func _groundRow() -> void:
	var stand: bool = not ResourceLoader.exists(NetOffer.STARTS)
	if stand:
		NetOffer.kindsOverride = ["folded range"]   # World's list stands in until sim/world/starts.gd is there
	var kinds: Array = NetOffer.startKinds()
	ok(not kinds.is_empty(), "ground: a list of kinds is readable (%s)" % ("a stand-in: sim/world/starts.gd isn't there yet" if stand else "World's, sim/world/starts.gd KINDS"))
	var kind: String = "" if kinds.is_empty() else String(kinds[0])
	var ring: Dictionary = WorldRingPick.arenaOf(WorldRingPick.roundSpec([1.0, 0.0, 0.0], 2400, 0.3))
	var pick: Dictionary = {"planet": 7, "planetGen": 3, "touch": 3, "arena": ring, "startKind": kind, "horde": false}
	var p: Array = await _join({"mode": pick})
	var h: PC = p[0]
	var j: PC = p[1]
	_row(j.hud, "game:" + String(p[2]))
	_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	var shown: bool = str(j.link.lan._matchInfo().get("start", "")) == kind and str(j.hud.lan.match_info.get("start", "")) == kind
	var theirs: Dictionary = NetWorld.digest(h.game.host.S)
	var mine: Dictionary = NetWorld.digest(j.game.host.S)
	var same: bool = j.game.host.setup_used.get("arena", {}) == ring and j.game.host.S.base.size() == 2400 and h.game.host.S.base.size() == 2400 \
			and mine.g == theirs.g and mine.t == theirs.t
	_row(j.hud, "start")
	_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	var keyed: bool = h.link.lan.net.hs.matchKey == j.link.lan.net.hs.matchKey and h.link.lan.net.hs.matchKey.contains(ring.c[0])
	var under: Array = []   # the ground under each fighter, on each PC, once the match runs
	for pc in [h, j]:
		var S: SimState = pc.game.host.S
		under.append([WorldTerrain.groundY(S, S.fighters[0].x, S.fighters[0].z), WorldTerrain.groundY(S, S.fighters[1].x, S.fighters[1].z)])
	var stood: bool = absf(under[0][0] - under[1][0]) < 0.5 and absf(under[0][1] - under[1][1]) < 0.5
	ok(stood, "ground: once the match runs, the ground under both fighters is the same on both PCs (host %s, joiner %s)" % [under[0], under[1]])
	ok(shown and same and keyed and h.hud.lan.in_match and j.hud.lan.in_match,
		"ground: the joiner builds the host's picked ring of 2400 columns, its warning card says \"%s\", both grounds and match keys agree (card %s, ground %s, keys %s; in match %s %s)" % [
		kind, shown, same, keyed, h.hud.lan.in_match, j.hud.lan.in_match])
	await _done([h, j])
	for r in [["ground", "the ground", "an arena of 2401 columns is refused before anything is built"],
			["kind", "the kind of ground", "a kind the game doesn't have is refused before anything is built"],
			["noground", "", "an offer that lost its arena is refused by the match key"]]:
		var q: Array = await _join({"mode": pick, "tamper": r[0]})
		var h2: PC = q[0]
		var j2: PC = q[1]
		_row(j2.hud, "game:" + String(q[2]))
		_frames([h2, j2], 200, func() -> bool: return j2.hud.lan.card == "failed")
		ok(j2.hud.lan.card == "failed" and j2.hud.lan.reason == "files" and j2.link.lan.net.hs.offerWhy == String(r[1]) and not j2.hud.lan.in_match and not h2.hud.lan.in_match,
			"ground: %s (card %s, reason %s, why \"%s\")" % [r[2], j2.hud.lan.card, j2.hud.lan.reason, j2.link.lan.net.hs.offerWhy])
		await _done([h2, j2])
	NetOffer.kindsOverride = []


## The host's attack speed (docs/combat/game-speed.md, the setup's "pace"): the joiner builds the host's, its warning card says it and the two
## match keys hold it; an offer that names a speed this game has no set for is refused ("files", "the attack speed").
func _paceRow() -> void:
	var p: Array = await _join({"mode": {"pace": "slower", "horde": true}})
	var h: PC = p[0]
	var j: PC = p[1]
	_row(j.hud, "game:" + String(p[2]))
	_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	var shown: bool = str(j.link.lan._matchInfo().get("pace", "")) == "slower" and str(j.hud.lan.match_info.get("pace", "")) == "slower"
	_row(j.hud, "start")
	_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	var built: bool = String(j.game.host.S.pace) == "slower" and String(h.game.host.S.pace) == "slower"
	var keyed: bool = h.link.lan.net.hs.matchKey == j.link.lan.net.hs.matchKey and h.link.lan.net.hs.matchKey.contains("\"pace\":\"slower\"")
	ok(shown and built and keyed and h.hud.lan.in_match and j.hud.lan.in_match,
		"pace: the joiner builds the host's attack speed, its warning card says so, and both match keys hold it (%s %s %s; in match %s %s)" % [shown, built, keyed, h.hud.lan.in_match, j.hud.lan.in_match])
	await _done([h, j])
	var q: Array = await _join({"mode": {"pace": "slower"}, "tamper": "pace"})
	var h2: PC = q[0]
	var j2: PC = q[1]
	_row(j2.hud, "game:" + String(q[2]))
	_frames([h2, j2], 200, func() -> bool: return j2.hud.lan.card == "failed")
	var refused: bool = j2.hud.lan.card == "failed" and j2.hud.lan.reason == "files" and j2.link.lan.net.hs.offerWhy == "the attack speed" and not j2.hud.lan.in_match
	ok(refused, "pace: an offer of a speed this game doesn't have is refused before anything is built (card %s, reason %s, why \"%s\")" % [j2.hud.lan.card, j2.hud.lan.reason, j2.link.lan.net.hs.offerWhy])
	await _done([h2, j2])


func _fakeRtc(pair: Dictionary, w: Array, home: String, public: String, mode: String) -> FakeRtc:
	rtcs += 1
	return FakeRtc.new(pair, w, "Fk%02d" % rtcs, home, public, mode)


## Two PCs for an online row, each link's WebRTC side the stand-in (none with noRtc), and both PCs' Reduce flashing locked on, as UI's online
## cards will lock it (Legal RL-362; the LAN rows do it through UI's Host and Join).
func _onlinePCs(o: Dictionary = {}) -> Array:
	_fresh()
	var pair: Dictionary = {}
	var w: Array = wire
	var h: PC = await _pc(HOST_AT, true, {})
	var j: PC = await _pc(JOIN_AT, false, {})
	var none: bool = bool(o.get("noRtc", false))
	var hp: String = String(o.get("hostPublic", ONLINE_HOST))
	var mode: String = String(o.get("mode", ""))
	h.link.rtcFn = func(): return null if none else _fakeRtc(pair, w, HOST_AT, hp, mode)
	j.link.rtcFn = func(): return null if none else _fakeRtc(pair, w, JOIN_AT, ONLINE_JOIN, mode)
	UiData.rf_net_lock = true
	for pc in [h, j]:
		pc.hud.opts["reduce_flashing"] = true
	return [h, j]


func _last(pc: PC, state: String) -> Dictionary:
	for i in range(pc.states.size() - 1, -1, -1):
		if String(pc.states[i].get("state", "")) == state:
			return pc.states[i]
	return {}


## The host's code made and swapped: the host's code from its state, and the joiner's reply from its own, or "" if one never came.
func _swapCodes(h: PC, j: PC) -> Array:
	h.link.host({"online": true})
	_frames([h, j], BUILD_FRAMES + 10, func() -> bool: return _names(h).has("online_host_code") or _names(h).has("failed"))
	var hostCode: String = String(_last(h, "online_host_code").get("code", ""))
	j.link.find({"online": true})
	_frames([h, j], 5)
	if hostCode != "":
		j.link.join(hostCode)
	_frames([h, j], 30, func() -> bool: return _names(j).has("online_join_reply") or _names(j).has("failed"))
	return [hostCode, String(_last(j, "online_join_reply").get("code", ""))]


## Online, the whole way (docs/net/plans/online-webrtc.md, part b), with the WebRTC side a stand-in.
func _onlineRow() -> void:
	var p: Array = await _onlinePCs()
	var h: PC = p[0]
	var j: PC = p[1]
	var avail: bool = h.link.online_available() and j.link.online_available()
	h.link.host({"online": true})
	_frames([h, j], BUILD_FRAMES + 10, func() -> bool: return _names(h).has("online_host_code"))
	var hostCode: String = String(_last(h, "online_host_code").get("code", ""))
	var hf: Dictionary = NetOnlineCode.read(hostCode, NetOnlineCode.OFFER)
	var hostPublic: bool = hf.why == "" and str(hf.cands) == str([[ONLINE_HOST, 50000]])
	j.link.find({"online": true})
	_frames([h, j], 5)
	var idle: bool = j.link.lan.online.state == "idle" and not _names(j).has("online_making")   # nothing made or sent before a paste (Legal B1)
	var junk: bool = not j.link.join("not a code") and j.link.paste_why() == "code_bad"
	var spaced: String = " " + hostCode.substr(0, 40).to_lower() + "\n" + hostCode.substr(40) + " "
	var took: bool = j.link.join(spaced) and j.link.paste_why() == ""
	_frames([h, j], 30, func() -> bool: return _names(j).has("online_join_reply"))
	var joinCode: String = String(_last(j, "online_join_reply").get("code", ""))
	var jf: Dictionary = NetOnlineCode.read(joinCode, NetOnlineCode.REPLY)
	var joinPublic: bool = jf.why == "" and str(jf.cands) == str([[ONLINE_JOIN, 50000]]) and int(jf.of) == NetOnlineCode.tagOf(hostCode)
	var kind: bool = not h.link.reply(hostCode) and h.link.paste_why() == "code_kind"
	var old: String = NetOnlineCode.encode({"kind": NetOnlineCode.REPLY, "mid": "0", "setup": "active", "ufrag": "Old1", "pwd": "abcdefghijklmnopqrstuv",
		"fp": jf.get("fp", PackedByteArray()), "cands": [[ONLINE_JOIN, 50000]], "of": (NetOnlineCode.tagOf(hostCode) + 1) & 0xFFFF})
	var stale: bool = old != "" and not h.link.reply(old) and h.link.paste_why() == "code_old"
	var taken: bool = h.link.reply(joinCode)
	ok(avail and hostPublic and idle and junk and took and joinPublic and kind and stale and taken,
		"online: the host's offer code and the joiner's reply carry only their internet address (no home address); nothing is made on the joiner before its paste; junk is code_bad, the host's own code code_kind, a reply for an earlier code code_old; a paste with spaces, a break and lower case is taken (%s %s %s %s %s %s %s %s %s; host %s)" % [
		avail, hostPublic, idle, junk, took, joinPublic, kind, stale, taken, str(_names(h))])
	_frames([h, j], 200, func() -> bool: return _names(j).has("join_warning"))
	var warned: bool = _names(j).has("join_warning") and j.link.lan.net != null and j.link.lan.net.session == null
	j.link.accept_warning()
	_frames([h, j], 200, func() -> bool: return h.link.in_match() and j.link.in_match())
	var both: bool = h.link.in_match() and j.link.in_match() and h.link.lan.net.hs.matchKey == j.link.lan.net.hs.matchKey and h.link.lan.net.tr is Cut
	_frames([h, j], 200)
	var sess: NetSession = h.link.lan.net.session if both else null
	var agree: bool = sess != null and sess.checksMatched > 0 and sess.desync.is_empty()
	var hOrder: bool = _inOrder(_names(h), ["online_making", "online_host_code", "online_connecting", "host_ready", "starting"])
	# This host is still building when the two connect (the stand-in game builds over frames), so the joiner is told the world is being built, with no "connecting" first.
	var jOrder: bool = _inOrder(_names(j), ["online_making", "online_join_reply", "join_building", "join_warning", "starting"])
	ok(warned and both and agree and hOrder and jOrder,
		"online: connected, the joiner's warning held until its press, then the match on both over the online link, and the two agree (warned %s, both %s, agree %s with %d check numbers matched, host's order %s, joiner's order %s; host %s; joiner %s)" % [
		warned, both, agree, sess.checksMatched if sess != null else -1, hOrder, jOrder, str(_names(h)), str(_names(j))])
	var kept: int = 0
	for pc in [h, j]:
		for st in pc.link.lan.stateLog:
			if String(st.get("state", "")).begins_with("online_") and st.has("code"):
				kept += 1
	var logText: String = FileAccess.get_file_as_string(DIR + "/lan-log.txt")
	var leaks: Array = []
	for needle in [hostCode, joinCode, hostCode.substr(0, 16), joinCode.substr(30, 16), ONLINE_HOST, ONLINE_JOIN, "candidate", "ice-ufrag", "ice-pwd", "fingerprint", "srflx"]:
		if String(needle) != "" and logText.contains(String(needle)):
			leaks.append(needle if not String(needle).begins_with(hostCode.substr(0, 8)) and not String(needle).begins_with(joinCode.substr(0, 8)) else "a code")
	ok(hostCode != "" and joinCode != "" and kept == 0 and logText.contains("online_host_code") and leaks.is_empty(),
		"online: no code in the state log, and no code, address or description in the LAN log, which names the online states (%d kept; %s)" % [kept, str(leaks)])
	await _done([h, j])


## Online by the cards, both ends at once: each PC's player presses their way from Play online to the match, as two people would (the host sends the code and the friend the reply: here,
## from one PC's clipboard to the other's). Then the friend leaves and the host is told. The row asks nothing of a link itself.
func _onlineCardsRow(mode: Dictionary) -> void:
	var p: Array = await _onlinePCs()
	var h: PC = p[0]
	var j: PC = p[1]
	var clip: Array = ["", ""]   # the host's clipboard and the joiner's
	h.hud.clip_write = func(t: String) -> void: clip[0] = t
	h.hud.clip_read = func() -> String: return clip[0]
	j.hud.clip_write = func(t: String) -> void: clip[1] = t
	j.hud.clip_read = func() -> String: return clip[1]
	UiData.rf_net_lock = false   # the cards lock Reduce flashing themselves (Legal RL-362)
	for pc in p:
		pc.game.mode = mode
		pc.hud.opts["reduce_flashing"] = false
		pc.hud.lan_link = pc.link   # handed over again: the menu reads what a link offers when it gets it
	var h0: bool = _row(h.hud, "online") and h.hud.lan.card == "on0" and _words(h.hud).contains(UiLanFlow.word("online_privacy")) and bool(h.hud.opts["reduce_flashing"])
	var h1: bool = _row(h.hud, "host") and h.link.lan == null   # the setup page and its warning: nothing is asked of the link yet
	var h2: bool = _row(h.hud, "start") and h.hud.lan.card == "onmaking"
	_frames([h, j], BUILD_FRAMES + 10, func() -> bool: return h.hud.lan.card == "onhost")
	var h3: bool = _row(h.hud, "copy") and clip[0] != ""
	UiData.rf_net_lock = false   # one process: the joiner's cards lock their own
	var j0: bool = _row(j.hud, "online") and j.hud.lan.card == "on0" and _words(j.hud).contains(UiLanFlow.word("online_privacy")) and bool(j.hud.opts["reduce_flashing"]) and j.link.lan == null
	var j1: bool = _row(j.hud, "join") and j.hud.lan.card == "onpaste" and j.link.lan != null and j.link.lan.online != null and j.link.lan.online.state == "idle"
	clip[1] = clip[0]   # the host's code, as it reaches the friend in a message
	var j2: bool = _row(j.hud, "paste")
	_frames([h, j], 30, func() -> bool: return j.hud.lan.card == "onreply")
	var j3: bool = _row(j.hud, "copy") and clip[1] != "" and clip[1] != clip[0]
	ok(h0 and h1 and h2 and h3 and j0 and j1 and j2 and j3,
		"online by the cards, %s: Play online shows the privacy words first and holds Reduce flashing on; Host makes a code at I understand, start and no sooner; Join makes nothing before the paste; each copies its code (%s %s %s %s; %s %s %s %s; host %s; joiner %s)" % [
		_modeName(mode), h0, h1, h2, h3, j0, j1, j2, j3, str(_names(h)), str(_names(j))])
	clip[0] = clip[1]   # and the reply, back to the host
	var h4: bool = _row(h.hud, "paste")
	_frames([h, j], 400, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP and str(j.hud._menu_cfg.get("mode", "")) == "lan_join")
	var warned: bool = str(j.hud._menu_cfg.get("mode", "")) == "lan_join" and j.link.lan != null and j.link.lan.net != null and j.link.lan.net.session == null
	var j4: bool = warned and _row(j.hud, "start")
	_frames([h, j], 600, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	_frames([h, j], 200)
	var both: bool = h.hud.lan.in_match and j.hud.lan.in_match and not bool(h.hud.menu_where()["open"]) and not bool(j.hud.menu_where()["open"])
	var sess: NetSession = h.link.lan.net.session if both else null
	var agree: bool = sess != null and sess.checksMatched > 0 and sess.desync.is_empty()
	ok(h4 and j4 and both and agree,
		"online by the cards, %s: the reply pasted, the joiner reads the warning and presses, and the match is on both screens with the menus gone, the two agreeing (%s %s %s %s; host %s; joiner %s)" % [
		_modeName(mode), h4, j4, both, agree, str(_names(h)), str(_names(j))])
	j.hud._lan_leave()   # the pause card's Main menu
	_frames([h, j], 600, func() -> bool: return h.hud.lan.gone)
	ok(h.hud.lan.gone and h.hud.lan.line == "gone",
		"online by the cards, %s: the friend leaves and the host's screen says so (%s, '%s'; host %s)" % [_modeName(mode), h.hud.lan.gone, h.hud.lan.line, str(_names(h).slice(-4))])
	await _done([h, j])


## Online, the host still building when the two games connect (a big planet). The host says it is building, and the joiner's card says the world is being built and waits, where a
## first call is given up after 2 s here (15 s in the game); then both play. A host that stops saying anything is still given up on, REMATCH_GIVE_UP_MS after the last it said.
func _onlineSlowHostRow() -> void:
	var p: Array = await _onlinePCs()
	var h: PC = p[0]
	var j: PC = p[1]
	j.hud.lan.online = true
	j.hud.lan.card = "onmaking"   # where UI's Paste leaves the card; the link is driven here, as in the Play again row
	h.game.buildFrames = 600   # ten seconds of frames
	var codes: Array = _swapCodes(h, j)
	var taken: bool = String(codes[1]) != "" and h.link.reply(String(codes[1]))
	_frames([h, j], 400, func() -> bool: return _names(j).has("failed"))
	var waited: bool = taken and h.game.left > 0 and not _names(j).has("failed")
	var said: bool = j.hud.lan.card == "getting" and _words(j.hud).contains(UiLanFlow.word("building"))
	ok(waited and said, "online, the host still building when the two connect: the joiner waits, and its card says the world is being built (%s %s, '%s'; joiner %s)" % [waited, said, _words(j.hud), str(_names(j))])
	_frames([h, j], 600, func() -> bool: return _names(j).has("join_warning") or _names(j).has("failed"))
	j.link.accept_warning()
	_frames([h, j], 400, func() -> bool: return h.link.in_match() and j.link.in_match())
	_frames([h, j], 200)
	var both: bool = h.link.in_match() and j.link.in_match()
	var sess: NetSession = h.link.lan.net.session if both else null
	var agree: bool = sess != null and sess.checksMatched > 0 and sess.desync.is_empty()
	ok(both and agree, "online, the slow host built: both play and agree (%s %s; joiner %s)" % [both, agree, str(_names(j))])
	await _done([h, j])
	p = await _onlinePCs()
	h = p[0]
	j = p[1]
	h.game.buildFrames = 1000000   # a host that never finishes
	codes = _swapCodes(h, j)
	taken = String(codes[1]) != "" and h.link.reply(String(codes[1]))
	_frames([h, j], 400)
	h.game.oneStep = true   # the host's game stops: it says nothing more
	_frames([h, j], 10)
	clockMs += NetLan.REMATCH_GIVE_UP_MS - 20000.0
	_frames([h, j], 10)
	var still: bool = not _names(j).has("failed")
	clockMs += 30000.0
	_frames([h, j], 10)
	ok(taken and still and String(_last(j, "failed").get("reason", "")) == "no_answer" and h.game.left > 0,
		"online, a host that stops saying anything: the joiner is still waiting short of %.0f s and gives up past it, no_answer (%s %s; joiner %s)" % [NetLan.REMATCH_GIVE_UP_MS / 1000.0, taken, still, str(_names(j))])
	await _done([h, j])


## Play again online, the joiner first and its next match 2.5 s longer to build than the host's: the next match starts on both, each PC hears "starting" for it, and both
## match-over cards close. Between the two matches an online link says "online_connecting", which is no state before a match.
func _onlineAgainRow() -> void:
	var p: Array = await _onlinePCs()
	var h: PC = p[0]
	var j: PC = p[1]
	for pc in p:
		pc.game.mode = ONE_ON_ONE   # the hook below ends a one-on-one; where the menus' default is a Pile-On the match never ended
		pc.hud.lan.online = true
		pc.hud.lan.card = "onmaking"   # where UI's Host and reply leave the card; the link is driven here, as in the row above
	h.hook = _endHook(ONE_ON_ONE)
	j.hook = _endHook(ONE_ON_ONE)
	var codes: Array = _swapCodes(h, j)
	var taken: bool = String(codes[1]) != "" and h.link.reply(codes[1])
	_frames([h, j], 200, func() -> bool: return _names(j).has("join_warning"))
	j.link.accept_warning()
	_frames([h, j], 200, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	var first: bool = taken and h.hud.lan.in_match and j.hud.lan.in_match
	_frames([h, j], PILE_ON_END_FRAMES, func() -> bool: return SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S))
	var ended: bool = SimCore.ended(h.game.host.S) and SimCore.ended(j.game.host.S)
	h.hud.show_pause_menu(true)
	j.hud.show_pause_menu(true)
	_frames([h, j], 10)
	j.game.buildFrames = 150
	var old: Array = [h.link.lan.net, j.link.lan.net]
	j.hud.pause_menu_choose("again")
	_frames([h, j], 30)
	h.hud.pause_menu_choose("again")
	var next := func() -> bool: return h.link.lan.net != old[0] and j.link.lan.net != old[1] and h.link.lan.net.session != null and j.link.lan.net.session != null
	_frames([h, j], 600, func() -> bool: return bool(next.call()) and not h.hud.is_pause_menu_open() and not j.hud.is_pause_menu_open())
	_frames([h, j], 200)
	var started: bool = bool(next.call()) and h.link.lan.rematches == 1 and j.link.lan.rematches == 1 and h.link.lan.seed == j.link.lan.seed
	var said: bool = _names(h).count("starting") == 2 and _names(j).count("starting") == 2
	var closed: bool = not h.hud.is_pause_menu_open() and not j.hud.is_pause_menu_open() and h.hud.lan.over == "" and j.hud.lan.over == ""
	var agree: bool = started and h.link.lan.net.session.checksMatched > 0 and h.link.lan.net.session.desync.is_empty()
	ok(first and ended and started and said and closed and agree,
		"play again online, the joiner first and its build the longer: the next match starts on both and agrees, each hears starting for it, and both cards close (%s %s %s %s %s %s; host %s; joiner %s)" % [
		first, ended, started, said, closed, agree, str(_names(h).slice(-7)), str(_names(j).slice(-7))])
	await _done([h, j])


## Online's failures, each on the failure card of the PC that meets it.
func _onlineFailRows() -> void:
	var p: Array = await _onlinePCs({"hostPublic": ""})
	var h: PC = p[0]
	h.link.host({"online": true})
	_frames([h, p[1]], BUILD_FRAMES + 10, func() -> bool: return _names(h).has("failed"))
	ok(not _names(h).has("failed"), "online: gathering reads complete with no address to carry: it is waited on, not failed at once (%s)" % str(_names(h)))
	_frames([h, p[1]], int(NetOnline.MAKE_MS * 60.0 / 1000.0), func() -> bool: return _names(h).has("failed"))
	ok(String(_last(h, "failed").get("reason", "")) == "no_internet" and h.hud.lan.card == "failed" and not _names(h).has("online_host_code"),
		"online, no_internet: no internet address came (only the home one), so no code is made: the failure card (%s)" % str(_names(h)))
	await _done(p)
	p = await _onlinePCs({"noRtc": true})
	h = p[0]
	var j: PC = p[1]
	h.link.host({"online": true})
	j.link.find({"online": true})
	var anyOffer: String = NetOnlineCode.encode({"kind": NetOnlineCode.OFFER, "mid": "0", "setup": "actpass", "ufrag": "Any1", "pwd": "abcdefghijklmnopqrstuv",
		"fp": PackedByteArray([1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32]), "cands": [[ONLINE_HOST, 50000]]})
	var pasted: bool = j.link.join(anyOffer)
	_frames([h, j], 10)
	ok(String(_last(h, "failed").get("reason", "")) == "no_webrtc" and String(_last(j, "failed").get("reason", "")) == "no_webrtc" and pasted,
		"online, no_webrtc: a copy that can't make the connection says so on Host and at the joiner's paste (%s; %s)" % [str(_names(h)), str(_names(j))])
	await _done(p)
	p = await _onlinePCs({"mode": "blocked"})
	h = p[0]
	j = p[1]
	var codes: Array = _swapCodes(h, j)
	var replied: bool = String(codes[1]) != "" and h.link.reply(String(codes[1]))
	_frames([h, j], 300, func() -> bool: return _names(h).has("failed") and _names(j).has("failed"))
	ok(replied and String(_last(h, "failed").get("reason", "")) == "no_route" and String(_last(j, "failed").get("reason", "")) == "no_route" and not h.link.in_match(),
		"online, no_route: a direct connection refused fails both cards (%s; %s)" % [str(_names(h)), str(_names(j))])
	await _done(p)
	p = await _onlinePCs({"mode": "silent"})
	h = p[0]
	j = p[1]
	codes = _swapCodes(h, j)
	replied = String(codes[1]) != "" and h.link.reply(String(codes[1]))
	var t0: float = clockMs
	_frames([h, j], int(NetOnline.CONNECT_MS / 1000.0 * 60.0) + 120, func() -> bool: return _names(h).has("failed"))
	var waited: float = clockMs - t0
	ok(replied and String(_last(h, "failed").get("reason", "")) == "no_route" and waited >= NetOnline.CONNECT_MS - 100.0,
		"online, no_route: a connection that never comes is waited out (%.0f s) on the host's card (%s)" % [waited / 1000.0, str(_names(h))])
	await _done(p)
	ok(not NetWebRtc.available(), "this build has no WebRTC add-on, so Online is not offered (NetWebRtc.available() is false)")


## A web build (ADR 0016: no browser version for players; the internal web build is a test tool): it offers neither Online nor the home
## network, and a native build offers the home network. control: the native build read as the web build, so the web half must fail.
func _webBuildRow(control: bool = false) -> void:
	var link := NetLanLink.new(null)
	NetWebRtc.webBuild = 0 if control else 1
	var web: bool = not NetWebRtc.available() and not link.online_available() and not link.lan_available()
	NetWebRtc.webBuild = 0
	var native: bool = link.lan_available()
	NetWebRtc.webBuild = -1
	ok(web and native, "a web build offers neither Online nor the home network, and a native build offers the home network (%s %s)" % [web, native])


## A copy that offers Online and not the home network (a friend's: the game's lan_play off, online_play on; Legal RL-339): its menu can
## start Play online and not Play over a network, its link refuses the home network's Host and Join, and Play online still works.
func _onlineOnlyRow() -> void:
	_fresh()
	var pair: Dictionary = {}
	var w: Array = wire
	var h: PC = await _pc(HOST_AT, true, {"onlineOnly": true})
	h.link.rtcFn = func(): return _fakeRtc(pair, w, HOST_AT, ONLINE_HOST, "")
	h.hud.lan_link = h.link   # handed over again: the menu reads what a link offers when it gets it
	var menu: bool = UiModes.ready("online") and not UiModes.ready("lan") and not h.link.lan_available()
	h.link.host({})
	var noHost: bool = h.link.lan == null and h.states.is_empty()
	h.link.find({})
	var noJoin: bool = h.link.lan == null and h.states.is_empty()
	UiData.rf_net_lock = true
	h.hud.opts["reduce_flashing"] = true
	h.link.host({"online": true})
	_frames([h], BUILD_FRAMES + 10, func() -> bool: return _names(h).has("online_host_code") or _names(h).has("failed"))
	var online: bool = _names(h).has("online_host_code")
	h.link.cancel()
	h.link.lanOn = true
	h.hud.lan_link = h.link
	var told: bool = UiModes.ready("lan")   # and with the home network on, the same menu does offer it
	ok(menu and noHost and noJoin and online and told,
		"online only (a friend's copy): the menu offers Play online and not the home network, the link refuses the home network's Host and Join, Play online makes its code, and with the network on the menu offers it (%s %s %s %s %s; %s)" % [menu, noHost, noJoin, online, told, str(_names(h))])
	await _done([h])


func _cancelRow() -> void:
	_fresh()
	var h: PC = await _pc(HOST_AT, true, {})
	_hostUp(h)
	_frames([h], BUILD_FRAMES + 10)
	var was: bool = h.game.host.lan != null
	h.hud.menu_action("back")
	_frames([h], 30)
	var names: Array = _names(h)
	var off: bool = names.size() > 0 and names[names.size() - 1] == "off" and not names.has("starting")
	var none: bool = h.game.host.lan == null and h.link.lan == null and not h.hud.lan.in_match and h.game.ended == 1
	ok(was and off and none, "cancel: the stream ends on off, never starting; no match starts and the game's ticks are its own again (%s)" % str(names))
	await _done([h])


## Legal RL-362: a joining PC whose saved Reduce flashing is off. UI holds it on from Play over a network; the link starts no match without it.
func _rfRow() -> void:
	_fresh()
	var h: PC = await _pc(HOST_AT, true, {})
	var j: PC = await _pc(JOIN_AT, false, {})
	j.hud.set_option("reduce_flashing", false)
	var offBefore: bool = not bool(j.hud.opts["reduce_flashing"]) and not j.game.lan_reduced()
	_row(j.hud, "lan")   # the joiner opens Play over a network first: one process holds one lock for both HUDs, where two PCs hold one each
	_hostUp(h)
	_frames([h, j], BUILD_FRAMES + 5)
	_row(j.hud, "join")
	var code: String = NetDiscovery.codeOf(HOST_AT)
	_frames([h, j], 180, func() -> bool: return j.hud._menu_rows().has("game:" + code))
	_row(j.hud, "game:" + code)
	_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	_row(j.hud, "start")
	_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	var on: bool = h.hud.lan.in_match and j.hud.lan.in_match and h.game.lan_reduced() and j.game.lan_reduced() and bool(j.hud.opts["reduce_flashing"])
	j.hud._lan_leave()
	_frames([h, j], 40)
	var back: bool = not bool(j.hud.opts["reduce_flashing"])
	ok(offBefore and on and back, "reduce flashing: a joining PC whose saved setting is off plays the match with it on and locked, and has its own choice back on leaving (%s %s %s)" % [offBefore, on, back])
	j.hud.set_option("reduce_flashing", true)
	await _done([h, j])


## The menus' way from the start menu to the match on both, on a new wire.
func _toMatch(h: PC, j: PC) -> bool:
	_fresh()
	_hostUp(h)
	_frames([h, j], BUILD_FRAMES + 5)
	_row(j.hud, "lan")
	_row(j.hud, "join")
	var code: String = NetDiscovery.codeOf(HOST_AT)
	_frames([h, j], 180, func() -> bool: return j.hud._menu_rows().has("game:" + code))
	_row(j.hud, "game:" + code)
	_frames([h, j], 200, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP)
	_row(j.hud, "start")
	_frames([h, j], 120, func() -> bool: return h.hud.lan.in_match and j.hud.lan.in_match)
	return h.hud.lan.in_match and j.hud.lan.in_match


## Joining and leaving (Netcode, 2026-12-22): once a PC has left, its link and session are freed (two of the link's callbacks pointed back at it,
## so every connection stayed in memory until the game closed), and the same two PCs can join again straight after.
func _leaveRow() -> void:
	var h: PC = await _pc(HOST_AT, true, {})
	var j: PC = await _pc(JOIN_AT, false, {})
	var played: int = 0
	var links: Array = []      # weak references to each connection's two links
	var sessions: Array = []   # ... and their two sessions
	for i in range(3):
		if _toMatch(h, j):
			played += 1
		_frames([h, j], 120)
		for pc in [h, j]:
			if pc.link.lan != null:
				links.append(weakref(pc.link.lan))
				if pc.link.lan.net != null and pc.link.lan.net.session != null:
					sessions.append(weakref(pc.link.lan.net.session))
			pc.hud._lan_leave()   # the pause card's Main menu
			pc.hud.show_start_menu(false)
		_frames([h, j], 200, func() -> bool: return h.link.leavingLans.is_empty() and j.link.leavingLans.is_empty())
	await process_frame
	ok(played == 3 and links.size() == 6 and sessions.size() == 6,
		"leave and join again: the same two PCs reach the match three times running (%d; %d links and %d sessions seen)" % [played, links.size(), sessions.size()])
	var held: Array = [links.filter(func(w): return w.get_ref() != null).size(), sessions.filter(func(w): return w.get_ref() != null).size()]
	ok(held == [0, 0], "leaving: every link and session is freed (%d links and %d sessions still held)" % held)
	await _done([h, j])


func _done(pcs: Array) -> void:
	for pc in pcs:
		var l = pc.link.lan
		if l != null and l.net != null and l.net.session != null:
			l.net.session.close()   # its checkpoint hashes awaited (a session let go with them running crashes at exit)
		for x in pc.link.leavingLans:
			if x.net != null and x.net.session != null:
				x.net.session.close()
		pc.hud.lan_link = null
		pc.hud.queue_free()
	await process_frame
