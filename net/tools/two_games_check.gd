extends SceneTree
## Netcode's two-games check (docs/net/pending/two-games-check/README.md): two copies of the game's own main scene in one process, as two PCs on one home
## network, their network links joined by the in-memory game link and discovery. NOTHING OPENS A SOCKET: each link's openFn and
## discoveryFn are set before any Host or Join and each PC is given its address, so none is looked up. Menus, loads, HUD cards and the
## tick loop are the game's own; bots play through the game's input path (SimHost.film_in). The link is made here the way main.gd makes
## it, because main.gd makes one only when it runs itself. It needs lan_play on, so it runs in Orb's state (tools/orb-state.mjs).
##
##   godot --headless --path . --script res://net/tools/two_games_check.gd -- --case=<case>
##     again   a Pile-On, then Play again after each run: each PC pressing first, and with either PC at half speed
##     duel    against each other: Play again after a K.O., each PC pressing first
##     late    a Pile-On to its last wave over a link that makes both PCs rewind, then Play again
##     drop    one PC goes silent, or leaves by Main menu (each of the two PCs): what the other one gets
##     pads-none    no pad is listed when the match starts, and pads turn up afterwards: each PC's pad must move its own fighter
##     pads-silent  a pad nobody touches is listed first: the pad used in the menus, and any other picked up later, must move the fighter
##             (both pads cases need Controls' switches.netSeat on in the tree they run in; off, they fail, as the copy would)
##   -- --negative-control  one PC's state is nudged by hand; it passes only if both PCs then say they differ
##   --profile=<name>        the link (NetLoopback.PROFILES), in place of the case's own
## It ends on "TWO GAMES: N check(s) failed" (tools/gate.mjs --verdict reads it). A case that stops half way fails.
##
## To keep it short, a match is run without its picture and sound (_light) except for the first seconds after anything changes, when
## every frame is the game's whole frame. A light frame still has the HUD read the match's state, as the game's own frame does: an end
## a PC learns by a rewind has no event, and only that read tells its HUD.

const HOST_AT := "192.168.1.20"   # stand-ins, as in lan_cards_check: nothing is sent to them
const JOIN_AT := "192.168.1.7"
const FULL_FOR: int = 90          # whole frames after a change
const CASES: Dictionary = {"again": "p80j", "duel": "p80j", "late": "p80j", "drop": "lan", "pads-none": "lan", "pads-silent": "lan", "pads-none-off": "lan", "pads-silent-off": "lan", "control": "lan"}
# The pads cases' device numbers: listed first and never touched; used in the menus; picked up during the match.
const SILENT: int = 11
const MENU: int = 12
const LATE: int = 13

var clockMs: float = 1000.0
var profile: String = ""
var bus
var wire: Array = []
var pc: Array = []
var fails: int = 0
var ran: int = 0
var T0: int = 0
var frameNo: int = 0
var fullUntil: int = 0
var finished: bool = false   # set by the case's last line
# the run's own controls, a function of the state and the tick alone, so both PCs and their re-runs act alike
var ctl: Dictionary = {"keep": true, "weak": false, "endAt": 1 << 30, "koAt": 1 << 30, "nudgeAt": 1 << 30}


class Cut extends NetLinkTransport:
	var tag: String = ""      # the PC it was watched on, and where its closing is noted (_watch)
	var closes: Array = []

	func isOpen() -> bool:
		return true

	func close() -> void:
		closes.append(tag)
		super.close()


class PC:
	var name: String
	var index: int = 0
	var main
	var hud
	var link
	var bot = null
	var silent: bool = false   # its game does not run at all
	var half: bool = false     # its game runs every other frame
	var states: Array = []
	var hooked = null          # the NetSession the hook is on


func ok(c: bool, s: String) -> void:
	ran += 1
	if not c:
		fails += 1
	print("%s  %s" % ["PASS" if c else "FAIL", s])


func say(s: String) -> void:
	print("      [%6.1f s] %s" % [float(Time.get_ticks_msec() - T0) / 1000.0, s])


func _init() -> void:
	_go.call_deferred()


func _go() -> void:
	T0 = Time.get_ticks_msec()
	var which: String = ""
	var asked: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--case="):
			which = a.get_slice("=", 1)
		elif a.begins_with("--profile="):
			asked = a.get_slice("=", 1)
		elif a == "--negative-control":
			which = "control"
	if not CASES.has(which):
		ok(false, "no case: give --case=again, duel, late or drop, or --negative-control")
		_end(which)
		return
	profile = asked if asked != "" else String(CASES[which])
	if not UiData.feature("lan_play"):
		ok(false, "lan_play is off in this tree: run it in Orb's state (tools/orb-state.mjs, on a copy)")
		_end(which)
		return
	UiPrefs.path = "user://ui_prefs_two_games.json"
	DirAccess.remove_absolute(UiPrefs.path)
	_newLink()
	var prof: Dictionary = NetLoopback.PROFILES[profile]
	print("two games: case %s, link %s (round trip %s ms, jitter %s ms, loss %s)" % [which, profile, str(prof.ping), str(prof.jitter), str(prof.loss)])
	pc = [await _make("host", 0, HOST_AT), await _make("joiner", 1, JOIN_AT)]
	if fails == 0:
		match which:
			"again": await _again()
			"duel": await _duel()
			"late": await _late()
			"drop": await _drop()
			"pads-none": await _pads(false)
			"pads-silent": await _pads(true)
			"pads-none-off": await _padsOff(false)
			"pads-silent-off": await _padsOff(true)
			"control": await _control()
		if not finished:
			ok(false, "the case stopped before its end (%d checks ran)" % ran)
	_end(which)


func _end(which: String) -> void:
	say("case %s: %d checks, %d s" % [which, ran, int(float(Time.get_ticks_msec() - T0) / 1000.0)])
	print("TWO GAMES: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


func _newLink() -> void:
	bus = NetDiscovery.Bus.new()
	var prof: Dictionary = NetLoopback.PROFILES[profile]
	wire = [NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 21), NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 23)]


func _make(name: String, index: int, addr: String) -> PC:
	var p := PC.new()
	p.name = name
	p.index = index
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	root.add_child(vp)
	var m = load("res://render/main.tscn").instantiate()
	m.manual = true
	vp.add_child(m)
	await process_frame
	p.main = m
	for fn in ["_step_load", "_sync_players", "_view_events"]:   # what _light calls, so a rename says so here
		if not m.has_method(fn):
			ok(false, "main.gd has no %s: this check's light frame needs bringing up to date" % fn)
	var n: int = 0
	while (m.boot != null or m.host.loading() or not m._build_queue.is_empty()) and n < 6000:
		m.frame(SimConst.DT)
		n += 1
		if n % 10 == 0:
			await process_frame
	if m.lan_link == null:   # main.gd makes it only when it runs itself: the same lines
		m.lan_link = load("res://net/lan_link.gd").new(m)
		m.lan_link.lanOn = true
		m.lan_link.onState = m.ui_hud.net_state
		m.ui_hud.lan_link = m.lan_link
	p.hud = m.ui_hud
	p.link = m.lan_link
	_wire(p, addr)
	say("%s: booted" % name)
	return p


func _wire(p: PC, addr: String) -> void:
	var L = p.link
	L.me = addr
	L.discoveryFn = func(a: String): return bus.join(a)
	L.openFn = func(isHost: bool, _a: String) -> NetTransport: return Cut.new(wire[0] if isHost else wire[1], wire[1] if isHost else wire[0], true)
	L.clock = func() -> float: return clockMs
	L.saveDir = ProjectSettings.globalize_path("user://two_games_%s" % p.name)
	var st: Array = p.states
	var h = p.hud
	L.onState = func(d: Dictionary) -> void:
		st.append(String(d.get("state", "")) + (" " + String(d.get("reason", "")) if d.has("reason") else ""))
		h.net_state(d)


# --- the frame ----------------------------------------------------------------------------------------------------------------------

func changed() -> void:
	fullUntil = frameNo + FULL_FOR


func frames(n: int, until: Callable = Callable()) -> int:
	for i in range(n):
		clockMs += 1000.0 / 60.0
		frameNo += 1
		for p in pc:
			if p.silent or (p.half and frameNo % 2 == 1):
				continue
			_drive(p)
			if frameNo < fullUntil or not inMatch(p) or p.hud.is_pause_menu_open():
				p.main.frame(SimConst.DT)
			else:
				_light(p)
		if until.is_valid() and bool(until.call()):
			return i + 1
		if i % 20 == 0:
			await process_frame
	return n


## main.frame without its picture and sound: the link, a load step, the ticks, the events to the HUD and the HUD's read of the state.
func _light(p: PC) -> void:
	var m = p.main
	m.lan_link.poll()
	if m.host.loading() or not m._build_queue.is_empty():
		m._step_load()
		return
	m.host.advance(SimConst.DT, 1280.0, 720.0)
	m._sync_players()
	m.ui_hud.refusals(m.host.hub.take_refusals())
	m._view_events()
	UiSimBridge.patch(m.ui_hud, m.host.S, m.host.hub)   # main.render_view's: without it an end learned by a rewind never reaches this HUD
	m.ui_hud.advance(0.0 if m.host.paused else SimConst.DT)
	m.host.pending_cues.clear()


func _drive(p: PC) -> void:
	var h = p.main.host
	h.film_in = [null, null]
	var s: NetSession = sess(p)
	if s == null:
		return
	if p.hooked != s:
		p.hooked = s
		s.perturb = _hook.bind(p.index)
	if p.bot != null and h.lan != null and not h.paused:
		var w: int = p.bot.next()
		h.film_in[h.lan.hubSlot] = NetSession.intentOf(w, p.bot.word)


## Runs after every run of a tick, re-runs too. keep: the players stay on their feet. weak: before the last wave the pack falls to one
## blow. endAt: from that tick the players are on their last legs, so the run ends. koAt: a match against each other ends by a K.O.
## nudgeAt: the negative control alone, on the host's PC only.
func _hook(S: SimState, t: int, who: int) -> void:
	if who == 0 and t == int(ctl.nudgeAt):
		S.fighters[0].hp -= 1.0
	if not S.hordeOn:
		if t < int(ctl.koAt) and ctl.keep:
			for k in range(2):
				S.fighters[k].hp = 100000.0
		if t == int(ctl.koAt) and S.stage == null and S.game.ko == null:
			SimDamage.ko(S, S.fighters[1], S.fighters[0])
		return
	if t < 200 or S.horde == null or S.horde.over != 0:
		return
	if t >= int(ctl.endAt):
		for k in range(SimHorde.seats):
			if S.fighters[k].hd.phase != 7:
				S.fighters[k].hp = 0.0
		return
	if ctl.keep:
		for k in range(SimHorde.seats):
			S.fighters[k].hp = 100000.0
	if ctl.weak and S.horde.wave < S.horde.count:
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = S.fighters[k]
			if not f.out and f.hd != null and f.hd.kind != 0:
				f.hp = minf(f.hp, 1.0)


# --- the menus and the cards ---------------------------------------------------------------------------------------------------------

func row(p: PC, id: String) -> bool:
	var rows: Array = p.hud._menu_rows()
	var i: int = rows.find(id)
	if i < 0:
		print("      %s: no row '%s' on menu page '%s'" % [p.name, id.get_slice(":", 0), p.hud._menu_page])
		return false
	p.hud._menu_focus = i
	p.hud.menu_action("accept")
	changed()
	return true


func sess(p: PC) -> NetSession:
	if p.link.lan == null or p.link.lan.net == null:
		return null
	return p.link.lan.net.session


func inMatch(p: PC) -> bool:
	return p.hud.lan.in_match and sess(p) != null


func both(cond: Callable) -> bool:
	return bool(cond.call(pc[0])) and bool(cond.call(pc[1]))


func words(p: PC) -> String:
	var s: NetSession = sess(p)
	if s == null:
		return "%s: no match" % p.name
	var S: SimState = p.main.host.S
	var wave: String = ", wave %d of %d" % [S.horde.wave, S.horde.count] if S.hordeOn else ""
	return "%s: tick %d, %d checkpoints, %d rewinds (deepest %d)%s" % [p.name, s.frame, s.checksMatched, s.rollbacks, s.maxDepth, wave]


func describe(p: PC) -> String:
	var su: Dictionary = p.main.host.setup_used
	var d: Dictionary = {}
	for k in ["planet", "horde", "waves", "pace", "aiLevel", "planetSize", "startKind"]:
		if su.has(k):
			d[k] = su[k]
	return JSON.stringify(d, "", true)


func agree(label: String, atLeast: int) -> void:
	var a: NetSession = sess(pc[0])
	var b: NetSession = sess(pc[1])
	var good: bool = a != null and b != null and a.desync.is_empty() and b.desync.is_empty() and a.checksMatched >= atLeast and b.checksMatched >= atLeast
	ok(good, "%s: the two PCs agree (%s; %s)" % [label, words(pc[0]), words(pc[1])])


## Host and Join through the menus, as two players do. True once both are in the match.
func connect_up(label: String, mode: String) -> bool:
	var h: PC = pc[0]
	var j: PC = pc[1]
	for p in pc:
		if p.hud.is_howto_open():
			p.hud.howto_action("close")
		if not p.hud.is_start_menu_open():
			p.hud.show_start_menu(false)
	await frames(10)
	h.hud._menu_cfg["net_mode"] = mode
	if h.hud._menu_rows().has("lan"):
		row(h, "lan")
	if not (row(h, "host") and row(h, "start")):
		ok(false, "%s: the host's menu" % label)
		return false
	await frames(2000, func() -> bool: return h.states.size() > 0 and h.states.back().begins_with("host_waiting") and not h.main.host.loading() and h.main.host.lan != null)
	if j.hud._menu_rows().has("lan"):
		row(j, "lan")
	row(j, "join")
	var game: String = "game:" + NetDiscovery.codeOf(HOST_AT)
	await frames(600, func() -> bool: return j.hud._menu_rows().has(game))
	row(j, game)
	await frames(3000, func() -> bool: return j.hud._menu_page == UiMenu.PAGE_SETUP or j.hud.lan.card == "failed")
	changed()
	row(j, "start")
	await frames(1200, func() -> bool: return both(inMatch))
	changed()
	var went: bool = both(inMatch)
	ok(went, "%s: both PCs are in the match (host %s; joiner %s)" % [label, str(h.states.slice(-4)), str(j.states.slice(-4))])
	return went


func cardsUp() -> bool:
	return both(func(p: PC) -> bool: return p.hud.is_pause_menu_open() and SimCore.ended(p.main.host.S))


## Each PC's result card and state, for a result line: which card is missing, and whether that PC's match had ended.
func cards() -> String:
	var out: Array = []
	for p in pc:
		out.append("%s card %s, ended %s" % [p.name, "up" if p.hud.is_pause_menu_open() else "not up", "yes" if SimCore.ended(p.main.host.S) else "no"])
	return "; ".join(out)


## A Pile-On run ended: both players down.
func run_end(label: String) -> void:
	ctl.endAt = sess(pc[0]).frame + 150
	changed()
	await frames(5400, func() -> bool: return pc[0].hud.is_pause_menu_open() and pc[1].hud.is_pause_menu_open())
	ok(cardsUp(), "%s: the run ends and both result cards come up (%s; %s; %s)" % [label, cards(), words(pc[0]), words(pc[1])])
	ctl.endAt = 1 << 30


## A match against each other ended by a K.O.
func ko_end(label: String) -> void:
	ctl.koAt = sess(pc[0]).frame + 150
	changed()
	await frames(1800, func() -> bool: return pc[0].hud.is_pause_menu_open() and pc[1].hud.is_pause_menu_open())
	ok(cardsUp(), "%s: the K.O. brings up both result cards (%s; %s; %s)" % [label, cards(), words(pc[0]), words(pc[1])])
	ctl.koAt = 1 << 30


## Play again: `first` presses, the other 45 frames later; halfPc runs at half speed until both are in the next match.
func again(label: String, first: int, halfPc: int = -1, choice: String = "again") -> void:
	var F: PC = pc[first]
	var O: PC = pc[1 - first]
	var old: Array = [pc[0].link.lan.net, pc[1].link.lan.net]
	if halfPc >= 0:
		pc[halfPc].half = true
	F.hud.pause_menu_choose(choice)
	changed()
	await frames(45)
	var said: String = "the presser's card says %s, the other's %s" % [F.hud.lan.over, O.hud.lan.over]
	O.hud.pause_menu_choose(choice)
	changed()
	var next := func(p: PC) -> bool: return p.link.lan != null and p.link.lan.net != old[p.index] and inMatch(p) and not p.hud.is_pause_menu_open()
	await frames(7200, func() -> bool: return both(next))
	changed()
	for p in pc:
		p.half = false
	await frames(240)
	var good: bool = both(func(p: PC) -> bool: return bool(next.call(p)) and not p.main.host.paused and p.hud.lan.over == "" and p.hud.lan.card == "" and not p.hud.is_start_menu_open() and sess(p).frame > 100)
	ok(good and describe(pc[0]) == describe(pc[1]), "%s: Play again with the %s pressing first starts the next match on both, the same one, and closes both cards (%s; %s / %s)" % [label, F.name, said, describe(pc[0]), describe(pc[1])])


# --- the cases -----------------------------------------------------------------------------------------------------------------------

func _again() -> void:
	var h: PC = pc[0]
	var j: PC = pc[1]
	# the joiner's own picks differ from the host's: none may reach the match
	j.main._waves = 9
	j.main._pace = "faster"
	j.main._horde = false
	j.main._ai_level = "hard"
	if not await connect_up("Pile-On", "pile_on"):
		return
	ok(describe(h) == describe(j), "Pile-On: both PCs built the host's match, whatever the joiner had picked (%s / %s)" % [describe(h), describe(j)])
	NetBot.brawler = true
	h.bot = NetBot.new(21, 0)
	j.bot = NetBot.new(21, 1)
	await frames(600)
	agree("Pile-On, played", 8)
	for c in [["the joiner first", 1, -1], ["the host first", 0, -1], ["the joiner first and slow", 1, 1], ["the joiner first, the host slow", 1, 0]]:
		await run_end("before " + String(c[0]))
		await again(String(c[0]), int(c[1]), int(c[2]))
		await frames(400)
		agree("the match after " + String(c[0]), 4)
	ok(sess(h).rollbacks > 0 and sess(j).rollbacks > 0, "the link made both PCs rewind (%d and %d)" % [sess(h).rollbacks, sess(j).rollbacks])
	finished = true


func _duel() -> void:
	var h: PC = pc[0]
	var j: PC = pc[1]
	NetBot.brawler = false
	if not await connect_up("against each other", "duel"):
		return
	ok(describe(h) == describe(j) and not h.main.host.S.hordeOn and not j.main.host.S.hordeOn, "against each other: both PCs built the host's match (%s / %s)" % [describe(h), describe(j)])
	h.bot = NetBot.new(22, 0)
	j.bot = NetBot.new(22, 1)
	await frames(600)
	agree("against each other, played", 8)
	for c in [["the joiner first", 1], ["the host first", 0]]:
		await ko_end("before " + String(c[0]))
		await again(String(c[0]), int(c[1]))
		await frames(400)
		agree("the match after " + String(c[0]), 4)
	ok(sess(h).rollbacks > 0 and sess(j).rollbacks > 0, "the link made both PCs rewind (%d and %d)" % [sess(h).rollbacks, sess(j).rollbacks])
	# Leave, then host and join again in the same run, as two players did on 27 December: nothing may still hold either PC's last link, session or connection, and each connection is closed.
	var closes: Array = []
	var was: Dictionary = _watch(closes)
	for p in pc:
		p.bot = null
		p.hud.show_pause_menu(false)
		p.hud.pause_menu_choose("menu")
		changed()
		await frames(120)
	for p in pc:
		if p.link.lan != null:
			p.link.leave()
	await frames(300)
	say("      after leaving, alive: %s; connections closed: %s" % [str(_alive(was)), str(closes)])
	for p in pc:
		p.hooked = null   # this check's own hold on the last session it hooked (_drive): what it keeps says nothing about the game
	ok(_alive(was).is_empty(), "after both leave, the game holds neither PC's last link, session or connection (alive: %s)" % str(_alive(was)))
	ok(closes.has("host") and closes.has("joiner"), "and each PC closed its connection (closed: %s)" % str(closes))
	await frames(600)   # ten seconds more, for anything that lets go late
	ok(_alive(was).is_empty(), "ten seconds later (alive: %s)" % str(_alive(was)))
	for p in pc:
		p.hud.show_start_menu(false)
	_newLink()
	if not await connect_up("against each other, again", "duel"):
		return
	ok(_alive(was).is_empty(), "and once they have joined again (alive: %s)" % str(_alive(was)))
	finished = true


## Weak references to each PC's link, session and connection, by name. Its own function, so that no local of a case holds one of them.
func _watch(closes: Array) -> Dictionary:
	var was: Dictionary = {}
	for p in pc:
		var tr = p.link.lan.net.tr
		tr.tag = p.name
		tr.closes = closes
		was["%s's link" % p.name] = weakref(p.link.lan)
		was["%s's session" % p.name] = weakref(sess(p))
		was["%s's connection" % p.name] = weakref(tr)
	return was


func _alive(was: Dictionary) -> Array:
	return was.keys().filter(func(what) -> bool: return (was[what] as WeakRef).get_ref() != null)


func _late() -> void:
	var h: PC = pc[0]
	var j: PC = pc[1]
	NetBot.brawler = true
	if not await connect_up("late wave", "pile_on"):
		return
	h.bot = NetBot.new(11, 0)
	j.bot = NetBot.new(11, 1)
	ctl.weak = true
	var seen: int = 0   # frames played in the last wave
	var wave: int = 0
	var start: int = frameNo
	var S: SimState = h.main.host.S
	while frameNo - start < 40000 and seen < 1800:
		await frames(600)
		S = h.main.host.S
		if sess(h) == null or sess(j) == null or not sess(h).desync.is_empty() or not sess(j).desync.is_empty() or S.horde.over != 0:
			break
		if S.horde.wave != wave:
			wave = S.horde.wave
			say(words(h))
		if S.horde.wave >= S.horde.count:
			seen += 600
	ok(S.horde.wave >= S.horde.count and seen >= 1800, "the run reached wave %d of %d and played %d frames in it" % [S.horde.wave, S.horde.count, seen])
	ok(sess(h).rollbacks > 0 and sess(j).rollbacks > 0, "the link made both PCs rewind (%d and %d)" % [sess(h).rollbacks, sess(j).rollbacks])
	agree("late wave", 100)
	ctl.weak = false
	await run_end("late wave")
	agree("the run's end", 100)
	await again("after the late run", 1)
	await frames(600)
	agree("the match after the late run", 4)
	finished = true


func _drop() -> void:
	var h: PC = pc[0]
	var j: PC = pc[1]
	NetBot.brawler = true
	# who goes and how: silent (its game stops: sleep, a lost network) or menu (Main menu)
	for c in [[1, "silent"], [0, "silent"], [1, "menu"], [0, "menu"]]:
		var gone: PC = pc[int(c[0])]
		var left: PC = pc[1 - int(c[0])]
		var how: String = String(c[1])
		var label: String = "%s %s" % [gone.name, "goes silent" if how == "silent" else "leaves by Main menu"]
		say("--- " + label)
		_newLink()
		if not await connect_up(label, "pile_on"):
			return
		h.bot = NetBot.new(3, 0)
		j.bot = NetBot.new(3, 1)
		await frames(900)
		agree(label + ", before", 8)
		var at: int = left.states.size()
		if how == "silent":
			gone.silent = true
		else:
			gone.hud.show_pause_menu(false)
			gone.hud.pause_menu_choose("menu")
		changed()
		var seenLines: Array = []
		var t0: int = frameNo
		for i in range(44):   # 11 s: past the 8 s after which a silent PC is given up
			await frames(15)
			if left.hud.lan.line != "" and (seenLines.is_empty() or seenLines.back() != left.hud.lan.line):
				seenLines.append(left.hud.lan.line)
		changed()
		var f0: int = sess(left).frame if sess(left) != null else -1
		await frames(300)
		var f1: int = sess(left).frame if sess(left) != null else -1
		var hasAi: bool = sess(left) != null and not sess(left).aiFrom.is_empty()
		var told: bool = seenLines.has("silent") and seenLines.has("gone") if how == "silent" else seenLines.has("gone") and left.states.slice(at).has("gone")
		ok(told, "%s: the other PC is told (lines %s; states %s; after %d frames)" % [label, str(seenLines), str(left.states.slice(at)), frameNo - t0])
		ok(f0 > 0 and f1 - f0 > 250 and hasAi, "%s: its match goes on, the computer in the empty seat (%d ticks in 300 frames)" % [label, f1 - f0])
		ctl.keep = false
		ctl.endAt = sess(left).frame + 150
		await frames(7200, func() -> bool: return left.hud.is_pause_menu_open())
		ctl.endAt = 1 << 30
		ctl.keep = true
		ok(left.hud.is_pause_menu_open() and SimCore.ended(left.main.host.S), "%s: the run left to one player ends and their result card comes up" % label)
		changed()
		await frames(120)
		var ids: Array = left.hud._pm_ids()
		ok(ids.has("menu") and not ids.has("again"), "%s: the card offers Main menu and no Play again (%s)" % [label, str(ids)])
		left.hud.pause_menu_choose("menu")
		changed()
		await frames(120)
		ok(not left.hud.is_pause_menu_open() and left.hud.is_start_menu_open() and left.link.lan == null, "%s: Main menu gets out, to the Host or Join page, with the link closed" % label)
		# the one who went starts afresh, as a restarted game would
		gone.silent = false
		if gone.link.lan != null:
			gone.link.leave()
		changed()
		await frames(300)
		for p in pc:
			p.bot = null
			p.hud.show_start_menu(false)
		await frames(30)
	finished = true


func _press(p: PC, dev: int, button: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.device = dev
		e.button_index = button
		e.pressed = down
		p.main._input(e)


func _stick(p: PC, dev: int, x: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = dev
	e.axis = JOY_AXIS_LEFT_X
	e.axis_value = x
	p.main._input(e)


## Start on `dev`: the pause menu opens, then the match goes on. It did even on the pad that moved nobody.
func _pauses(p: PC, dev: int) -> bool:
	_press(p, dev, JOY_BUTTON_START)
	changed()
	await frames(30)
	var up: bool = p.hud.is_pause_menu_open()
	p.hud.toggle_pause_menu()
	changed()
	await frames(60)
	return up


## Push `dev`'s left stick on p: true when p's fighter gets it on the OTHER PC. The link carries p's own seat and no other, so a
## pad the hub gave the far seat never arrives. When nothing arrives it prints what did: the neutral word alone is what the dead
## controller of 27 December left on record.
func _arrives(p: PC, dev: int, x: float) -> bool:
	var other: PC = pc[1 - p.index]
	var from: int = sess(other).frame
	_stick(p, dev, x)
	changed()
	await frames(90)
	var slot: int = p.link.lan.hubSlot
	var s: NetSession = sess(other)
	var got: bool = false
	var words: Dictionary = {}
	for t in range(from, s.frame):
		if s.hasInput(slot, t):
			var w: int = s.confirmedInput(slot, t)
			words[w] = true
			got = got or absf(NetSession.intentOf(w).mx) > 0.5
	if not got:
		say("%s's push: the other PC had only these words from that seat: %s" % [p.name, str(words.keys())])
	_stick(p, dev, 0.0)
	await frames(60)
	return got


## Host and Join with the pads each PC lists set by hand (a: none at the start; b: a silent one first), then other pads press and push.
## The first match of the run is a fresh start; the second mode is a later join in the same run.
func _pads(silent: bool) -> void:
	NetBot.brawler = false
	var listed: Array = [[], []]
	for k in range(2):
		pc[k].main.pad_list = func() -> Array: return listed[k]
	for mode in ["duel", "pile_on"]:
		var label: String = "%s, %s" % ["a silent pad listed first" if silent else "no pad listed at the start", mode]
		say("--- " + label)
		_newLink()
		for p in pc:   # the menus, with the pad in hand
			listed[p.index].clear()
			if silent:
				listed[p.index].append_array([SILENT, MENU, LATE])
			p.bot = null
			if p.hud.is_howto_open():
				p.hud.howto_action("close")
			if not p.hud.is_start_menu_open():
				p.hud.show_start_menu(false)
			if silent:
				_press(p, MENU, JOY_BUTTON_DPAD_UP)
		await frames(10)
		if not await connect_up(label, mode):
			return
		if not silent:
			for k in range(2):
				listed[k].append_array([MENU, LATE])
		await frames(300)
		for p in pc:
			var who: String = "%s: the %s" % [label, p.name]
			if silent:
				ok(await _arrives(p, MENU, 1.0), "%s's pad from the menus moves their fighter, nothing pressed in the match" % who)
			_press(p, MENU, JOY_BUTTON_A)
			await frames(60)
			ok(await _arrives(p, MENU, -1.0), "%s's pad moves their fighter after a press" % who)
			ok(await _pauses(p, MENU), "%s's Start pauses the match" % who)
			ok(await _arrives(p, LATE, 1.0), "%s's stick alone on another pad takes their seat" % who)
			_press(p, LATE, JOY_BUTTON_A)
			await frames(60)
			ok(await _arrives(p, LATE, -1.0), "%s's other pad moves their fighter after a press on it" % who)
			ok(await _arrives(p, MENU, 1.0), "%s's first pad takes it back" % who)
		agree(label + ", after the pads", 8)
		for p in pc:   # both leave by Main menu
			if p.link.lan != null:
				p.hud.show_pause_menu(false)
				p.hud.pause_menu_choose("menu")
				changed()
				await frames(120)
		for p in pc:
			if p.link.lan != null:
				p.link.leave()
		await frames(300)
		for p in pc:
			p.hud.show_start_menu(false)
		await frames(30)
	finished = true


## One PC's state is changed by hand, once: both PCs must say they differ. Without this a check that compares nothing would pass.
## The control for the two pads cases (the dead controller of 27 December): with the seat rule a match used before switches.netSeat, forced here whatever the data says, the joining PC's pad
## must be dead. With no pad listed at the start its seat's record is then the two words the real match left, neutral and then neutral in physical mode; with a silent pad listed first, the
## first word alone. Start still pauses. If the pad moves here, the two pads cases no longer show that the rule is what mends it.
func _padsOff(silent: bool) -> void:
	SimInputData.netSeatForce = 0
	NetBot.brawler = false
	var listed: Array = [[], []]
	for k in range(2):
		pc[k].main.pad_list = func() -> Array: return listed[k]
	for nth in ["first", "second"]:
		var label: String = "the old seat rule, the %s match, %s" % [nth, "a silent pad listed first" if silent else "no pad listed at the start"]
		_newLink()
		for q in pc:   # the menus, with the pad in hand, as in _pads
			listed[q.index].clear()
			q.bot = null
			if silent:
				listed[q.index].append_array([SILENT, MENU, LATE])
			if q.hud.is_howto_open():
				q.hud.howto_action("close")
			if not q.hud.is_start_menu_open():
				q.hud.show_start_menu(false)
			if silent:
				_press(q, MENU, JOY_BUTTON_DPAD_UP)
		await frames(10)
		if not await connect_up(label, "duel"):
			return
		if not silent:
			for k in range(2):
				listed[k].append_array([MENU, LATE])
		await frames(300)
		var p: PC = pc[1]
		_press(p, MENU, JOY_BUTTON_A)
		await frames(60)
		var got: bool = await _arrives(p, MENU, -1.0)
		ok(not got, "%s: the joiner's pad is dead after a press on it" % label)
		var s: NetSession = sess(p)
		var words: Array = []
		for t in range(s.frame):
			if s.hasInput(p.link.lan.hubSlot, t):
				var w: int = s.confirmedInput(p.link.lan.hubSlot, t)
				if words.is_empty() or words.back() != w:
					words.append(w)
		ok(words == ([32639] if silent else [32639, 98175]), "%s: the joiner's record holds %s" % [label, str(words)])
		var paused: bool = await _pauses(p, MENU)
		ok(paused, "%s: the joiner's Start pauses the match" % label)
		# both leave by Main menu, as in _pads, so the second match starts in the same two games
		for q in pc:
			if q.link.lan != null:
				q.hud.show_pause_menu(false)
				q.hud.pause_menu_choose("menu")
				changed()
				await frames(120)
		for q in pc:
			if q.link.lan != null:
				q.link.leave()
		await frames(300)
		for q in pc:
			q.hud.show_start_menu(false)
		await frames(30)
	finished = true


func _control() -> void:
	var h: PC = pc[0]
	var j: PC = pc[1]
	NetBot.brawler = false
	if not await connect_up("control", "duel"):
		return
	h.bot = NetBot.new(22, 0)
	j.bot = NetBot.new(22, 1)
	await frames(600)
	agree("control, before the nudge", 8)
	ctl.keep = false
	ctl.nudgeAt = sess(h).frame + 60
	changed()
	await frames(900, func() -> bool: return sess(pc[0]) != null and sess(pc[1]) != null and not sess(pc[0]).desync.is_empty() and not sess(pc[1]).desync.is_empty())
	ok(sess(h) != null and sess(j) != null and not sess(h).desync.is_empty() and not sess(j).desync.is_empty(), "negative control: with one PC's fighter nudged by hand, both PCs say they differ")
	finished = true
