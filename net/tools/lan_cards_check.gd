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
##   cancel: the stream says off and never starting, no match starts, the game's ticks are its own;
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
## Play again row with it off from the match-over card on; and with Play again kept on an end that is undone (NetLan.againLoose), the corrected end's row must fail.
## It passes only if each does.

const ARENA: Dictionary = {"v2": [true, true], "assists": [[], []], "intro": false, "world": "arena"}   # quick to build; the menu's planet is the game's business
const HOST_AT: String = "192.168.1.20"
const JOIN_AT: String = "192.168.1.7"
const NOBODY_AT: String = "192.168.1.99"
const BUILD_FRAMES: int = 20   # the stand-in game builds a match over this many frames, as a planet loads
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


## The SimHost's part the link reads and sets.
class Host:
	var S: SimState
	var setup_used: Dictionary = {}
	var lan = null


## main.gd's part for the link (lan_match, lan_start, lan_building, lan_end, lan_reduced), building the match over frames.
class Game:
	var host := Host.new()
	var hud: UiHud
	var left: int = 0
	var job: Array = []
	var starts: int = 0
	var bendWorld: bool = false   # this PC's world comes out different (the world failure)
	var ended: int = 0
	var held: bool = false        # the held rows: SimHost.paused, as main.gd keeps it from the HUD's signals (_hold_for_overlay and the pause menu's)
	var _resume: bool = false
	var linkTicks: int = 0        # ticks the game ran through the link
	var mode: Dictionary = {}     # what the menus' mode adds to the host's setup ({"horde": true}: a Pile-On)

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
		left = BUILD_FRAMES

	func lan_building() -> bool:
		return left > 0

	func lan_end() -> void:
		ended += 1

	func lan_reduced() -> bool:
		return UiData.rf_locked() and hud != null and bool(hud.opts.get("reduce_flashing", false))

	func frame() -> void:
		if left > 0:
			left -= 1
			if left == 0:
				SimCore.newMatch(host.S, int(job[0]), job[1], job[2])
				host.setup_used = (job[2] as Dictionary).duplicate(true)
				if bendWorld:
					var b = host.S.base
					b[0] = b[0] + 1.0
					host.S.base = b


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
		NetLan.againLoose = true   # Play again kept on an end that is undone, and sent before it's sure
		before = fails
		await _undoneRow(false)
		var loose: int = fails - before
		NetLan.againLoose = false
		print("  with Play again kept on an end that is undone, %d of the corrected end's rows failed" % loose)
		fails = 0
		var all: bool = hostMissed > 0 and joinMissed > 0 and failMissed > 0 and earlyHost > 0 and earlyJoin > 0 and quietJoin > 0 and quietAgain > 0 and loose > 0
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
	for mode in [ONE_ON_ONE, PILE_ON]:
		await _againRow(mode)
	await _heldHostRow()
	await _heldJoinRow()
	for mode in [ONE_ON_ONE, PILE_ON]:
		await _heldAgainRow(false, mode)
	for mode in [ONE_ON_ONE, PILE_ON]:
		await _undoneRow(false, mode)
		await _undoneRow(true, mode)
		await _missedRow(false, mode)
		await _missedRow(true, mode)
	await _cancelRow()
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
		return NetLinkTransport.new(wire[0] if isHost else wire[1], wire[1] if isHost else wire[0], true)
	pc.game.mode = opts.get("mode", {})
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
	var waiting: bool = h.hud.lan.over == "waiting" and str(h.hud.pause_menu_plan()["facts_lines"]).contains("press Play again")
	var wants: bool = j.hud.lan.over == "wants" and str(j.hud.pause_menu_plan()["facts_lines"]).contains("wants to play again")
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
