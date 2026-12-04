class_name NetLanLink
extends RefCounted
## Play over a network, the game's side (docs/ui/lan-cards.md section 8a; docs/net/plans/lan-host-join.md): the one object UI's HUD
## is given (UiHud.lan_link). It makes a NetLan for each Host or Join (NetLan.cancel() is final), passes its states to the HUD
## (onState -> UiHud.net_state), asks the game to build the match (the host's from the menu's choices, the one a joining PC adopts, a
## rematch), and hands the game's ticks to the NetLan once that match is built, so no tick runs on it before the friend's.
##
## The game (render/core/main.gd, or a check's stand-in) is duck-typed, so no net class is named outside net/:
##   lan_match(cfg) -> {seed, setup}         the match the menu's choices make (no intro: a network match plays none)
##   lan_start(seed, ai, setup, slot)        start it, this PC's player on the hub's `slot` (a joining PC plays the second fighter); its
##                                           planet may load over frames
##   lan_building() -> bool                  ... and says so while it does
##   lan_end()                               the network match is over for this PC (left or cancelled)
##   lan_reduced() -> bool                   Reduce flashing is on and locked here (Legal RL-362: UI holds it on from Host or Join);
##                                           no match starts while it says false (NetLan.mayPlayFn)
##   host                                    the SimHost: S, setup_used, and `lan`, the NetLan its ticks go through (null: none)
## The game calls poll() every frame, while a planet loads too, before its own ticks.
##
## This PC's home-network address is found here (homeAddress) and kept in memory only, never in a file or a log (Orb's rule, Legal
## RL-230 and RL-338). A virtual, VPN or ZeroTier adapter is never used (RL-224).

const GIVE_UP_MS: float = 15000.0   # a joining PC that hears nothing this long fails no_answer (the plan's 15 s)
const VIRTUAL: Array = ["zerotier", "vpn", "virtual", "vethernet", "vmware", "vbox", "hyper-v", "wsl", "docker", "tailscale", "hamachi", "wireguard", "openvpn", "tap-windows", "loopback", "bluetooth"]

var game
var lan: NetLan = null          # this Host or Join's link (null: none)
var onState: Callable           # (Dictionary) -> void: UiHud.net_state
var me: String = ""             # this PC's home-network address ("" until a Host or Join needs it)
var discoveryFn: Callable       # (me) -> NetDiscovery.Link: the home network's discovery; none: the game's UDP one (NetDiscoveryUdp)
var openFn: Callable            # NetLan.openFn: a check's in-memory link; none: ENet on the port
var clock: Callable             # () -> ms; none: the wall clock
var giveUpMs: float = GIVE_UP_MS
var saveDir: String = ""        # NetLan.saveDir ("": beside the game)
var leavingLans: Array = []     # NetLans saying bye after leave(), framed until they close
var _role: String = ""          # "host" or "join"
var _startReq: Array = []       # [seed, ai, setup]: a match for the game to start on the next poll (never inside the game's own tick)
var _building: bool = false     # the game is building the match this link asked for
var _discLink = null            # the discovery link of this Host or Join, closed with it


func _init(game_) -> void:
	game = game_


## UI's Host: the match from the menu's choices, built here, then waited on (host_waiting, with this PC's code).
func host(cfg: Dictionary) -> void:
	_drop()
	_role = "host"
	if not _haveHome():
		return
	lan = _newLan()
	_discLink = _discovery()
	lan.host(me, _discLink)
	var m: Dictionary = game.lan_match(cfg)
	lan.seed = int(m.seed)
	_startReq = [int(m.seed), NetLan.AI.duplicate(), (m.setup as Dictionary).duplicate(true)]


## UI's Join: look for games (join_looking, with the list).
func find() -> void:
	_drop()
	_role = "join"
	if not _haveHome():
		return
	lan = _newLan()
	lan.adoptOffers = true    # this PC builds the host's match from its offer (PROTO 10)
	lan.needWarning = true    # ... and its hello waits for the warning (Legal RL-337)
	lan.joinGiveUpMs = giveUpMs
	_discLink = _discovery()
	lan.find(me, _discLink)


## UI's pick, or a typed code. False if it isn't a code of this home network.
func join(code: String) -> bool:
	return lan != null and _role == "join" and lan.join(code)


func accept_warning() -> void:
	if lan != null:
		lan.accept_warning()


func play_again() -> void:
	if lan != null:
		lan.play_again()


## Stop (UI's Cancel and Back). NetLan.cancel() is final: the next Host or Join makes a new one. The stream says "off".
func cancel() -> void:
	if lan == null:
		return
	lan.cancel()
	lan.poll(_now())
	_clear()


## Back to menu, and the pause card's Main menu and Quit: bye for a moment, then closed. The game's ticks are its own again.
func leave() -> void:
	if lan == null:
		return
	lan.leave()
	if lan.leaving():
		leavingLans.append(lan)
	_clear()


## UI's Save a report: NetLan's match file, "" before a match (the HUD's one-press zip then covers it).
func save_report() -> String:
	return lan.save_report() if lan != null else ""


## F9 and the report keys in a network match (the game routes UI's report-this here while in_match()).
func report(tags: String, note: String) -> String:
	return lan.report(tags, note) if lan != null else ""


func in_match() -> bool:
	return lan != null and lan.net != null and lan.net.session != null


## The fighter this PC plays: the host the first, a joining PC the second.
func local_slot() -> int:
	return lan.local if lan != null else 0


## Every frame of the game, before its ticks (a planet loading too): the match to start, the link's frame while the game's ticks
## don't go through it yet, and the hand-over once its match is built.
func poll() -> void:
	var now: float = _now()
	for l in leavingLans.duplicate():
		l.poll(now)
		if not l.leaving():
			leavingLans.erase(l)
	if lan == null:
		return
	if not _startReq.is_empty():
		var r: Array = _startReq
		_startReq = []
		_building = true
		game.lan_start(r[0], r[1], r[2], lan.hubSlot)
	if _building and not bool(game.lan_building()):
		_building = false
	if game.host.lan == lan:
		lan.poll(now)   # the game's ticks run the link; the frame's discovery, after-match and states (and a rematch's build)
		return
	if _role == "host":
		lan.poll(now)   # discovery and host_waiting while its match is built
		if not _building and lan.failed == "":
			game.host.lan = lan   # built: from now its ticks go through the link, so none runs before the friend's
	else:
		lan.pump(now)   # the call, the host's offer, this PC's build of it and the warning
		if lan.adoptBuilt() and not _building:
			game.host.lan = lan


func _newLan() -> NetLan:
	var l := NetLan.new(game.host, {})
	l.sayTitle = false
	l.reportBanner = false   # UI's report-this shows its own notice
	l.saveDir = saveDir
	var dir: String = saveDir if saveDir != "" else OS.get_executable_path().get_base_dir().path_join(NetLan.SAVE_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	l.args["lan-log"] = dir.path_join("lan-log.txt")   # the LAN log in the saved folder, which the one-press report zip carries: a failure before a match leaves no match file
	l.openFn = openFn
	l.clock = clock if clock.is_valid() else Callable()
	l.onNetState = func(s: Dictionary) -> void:
		if onState.is_valid():
			onState.call(s)
	l.adoptFn = func(sd: int, ai: Dictionary, su: Dictionary) -> void:
		_startReq = [sd, ai.duplicate(true), su.duplicate(true)]   # started on the next poll, outside the game's tick
	l.buildingFn = func() -> bool: return not _startReq.is_empty() or _building
	l.mayPlayFn = func() -> bool: return bool(game.lan_reduced())
	return l


## This PC's address on its home network, or a failure card if it has none.
func _haveHome() -> bool:
	if me == "":
		me = homeAddress()
	if me != "":
		return true
	if onState.is_valid():
		onState.call({"state": "failed", "reason": "port" if _role == "host" else "no_answer"})
	return false


func _discovery():
	if discoveryFn.is_valid():
		return discoveryFn.call(me)
	var u := NetDiscoveryUdp.new(NetDiscovery.PORT)
	u.broadcastTo = NetDiscovery.prefixOf(me) + "255"   # the home network's own broadcast, not every adapter's
	return u


func _closeDiscovery() -> void:
	if _discLink != null and _discLink.has_method("close"):
		_discLink.close()
	_discLink = null


func _detach() -> void:
	if game != null and game.host != null and lan != null and game.host.lan == lan:
		game.host.lan = null
		game.lan_end()


## A new Host or Join: the last one stopped first.
func _drop() -> void:
	if lan != null:
		lan.cancel()
	_clear()


func _clear() -> void:
	_detach()
	_closeDiscovery()
	lan = null
	_startReq = []
	_building = false


func _now() -> float:
	return float(clock.call()) if clock.is_valid() else float(Time.get_ticks_usec()) / 1000.0


## The first private IPv4 address (10/8, 172.16/12, 192.168/16) on an adapter that isn't virtual, a VPN or ZeroTier; "" if none.
static func homeAddress() -> String:
	for itf in IP.get_local_interfaces():
		var label: String = (String(itf.get("friendly", "")) + " " + String(itf.get("name", ""))).to_lower()
		if VIRTUAL.any(func(v: String) -> bool: return label.contains(v)):
			continue
		for a in itf.get("addresses", []):
			if isHome(String(a)):
				return String(a)
	return ""


static func isHome(a: String) -> bool:
	var p: PackedStringArray = a.split(".")
	if p.size() != 4 or not p[0].is_valid_int() or not p[1].is_valid_int():
		return false
	var o0: int = int(p[0])
	var o1: int = int(p[1])
	return o0 == 10 or (o0 == 192 and o1 == 168) or (o0 == 172 and o1 >= 16 and o1 <= 31)
