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
##   lan_build_progress() -> float          ... and how far it has got, 0 to 1 (optional: a game without it shows no percent)
##   lan_end()                               the network match is over for this PC (left or cancelled)
##   lan_reduced() -> bool                   Reduce flashing is on and locked here (Legal RL-362: UI holds it on from Host or Join);
##                                           no match starts while it says false (NetLan.mayPlayFn)
##   host                                    the SimHost: S, setup_used, and `lan`, the NetLan its ticks go through (null: none)
## Online (docs/net/plans/online-webrtc.md): host({"online": true, ...}) makes the offer code while the match builds; find({"online": true})
## readies the joiner's paste box; join(code) takes the host's code, reply(code) the friend's reply on the host; paste_why() says why a paste
## wasn't taken. online_available() says whether this copy can play online at all. A code is an address (Legal B3): it reaches UI in the
## state for its card, and nothing here keeps or logs it.
## The game calls poll() every frame, while a planet loads too, before its own ticks.
##
## This PC's home-network address is found here (homeAddress) and kept in memory only, never in a file or a log (Orb's rule, Legal
## RL-230 and RL-338). A virtual, VPN or ZeroTier adapter is never used (RL-224).

const GIVE_UP_MS: float = 15000.0   # a joining PC that hears nothing this long fails no_answer (the plan's 15 s)
const VIRTUAL: Array = ["zerotier", "vpn", "virtual", "vethernet", "vmware", "vbox", "hyper-v", "wsl", "docker", "tailscale", "hamachi", "wireguard", "openvpn", "tap-windows", "loopback", "bluetooth"]

var game
var rtcFn: Callable             # () -> the WebRTC side for one Host or Join: a check's stand-in; none: NetWebRtc (the add-on)
var lan: NetLan = null          # this Host or Join's link (null: none)
var onState: Callable           # (Dictionary) -> void: UiHud.net_state
var me: String = ""             # this PC's home-network address ("" until a Host or Join needs it)
var discoveryFn: Callable       # (me) -> NetDiscovery.Link: the home network's discovery; none: the game's UDP one (NetDiscoveryUdp)
var openFn: Callable            # NetLan.openFn: a check's in-memory link; none: ENet on the port
var clock: Callable             # () -> ms; none: the wall clock
var giveUpMs: float = GIVE_UP_MS
var saveDir: String = ""        # NetLan.saveDir ("": beside the game)
var lanOn: bool = true          # this copy offers the home network (the game's lan_play switch); off: Online only, as a friend's copy is (Legal RL-339)
var leavingLans: Array = []     # NetLans saying bye after leave(), framed until they close
var _role: String = ""          # "host" or "join"
var _startReq: Array = []       # [seed, ai, setup]: a match for the game to start on the next poll (never inside the game's own tick)
var _building: bool = false     # the game is building the match this link asked for
var _drops: int = 0             # the game's count of dropped builds (SimHost.load_drops) when this one was asked for
static var dropBlind: bool = false   # a check's negative control: a dropped build reads as built
var _discLink = null            # the discovery link of this Host or Join, closed with it
var _dressed: String = ""       # the looks last put on a network match's fighters: this PC's slot and the friend's pick


func _init(game_) -> void:
	game = game_


## UI's Host: the match from the menu's choices, built here, then waited on (host_waiting, with this PC's code).
func host(cfg: Dictionary) -> void:
	_drop()
	_role = "host"
	if bool(cfg.get("online", false)):
		lan = _newLan()
		lan.hostOnline(NetOnline.new(NetOnlineCode.OFFER, _rtc()), _now())
	else:
		if not lanOn or not _haveHome():
			return
		lan = _newLan()
		_discLink = _discovery()
		lan.host(me, _discLink)
	var m: Dictionary = game.lan_match(cfg)
	lan.seed = int(m.seed)
	_startReq = [int(m.seed), NetLan.AI.duplicate(), NetLan.marked(NetLan.picked((m.setup as Dictionary).duplicate(true), cfg), cfg)]


## UI's Join: look for games (join_looking, with the list); online ({"online": true}), the paste box, and nothing sent until a paste.
func find(cfg: Dictionary = {}) -> void:
	_drop()
	_role = "join"
	var on: bool = bool(cfg.get("online", false))
	if not on and (not lanOn or not _haveHome()):
		return
	lan = _newLan()
	lan.adoptOffers = true    # this PC builds the host's match from its offer (PROTO 10)
	lan.needWarning = true    # ... and its hello waits for the warning (Legal RL-337)
	lan.joinGiveUpMs = giveUpMs
	if on:
		lan.findOnline(NetOnline.new(NetOnlineCode.REPLY, _rtc()))
		return
	_discLink = _discovery()
	lan.find(me, _discLink)


## UI's pick, or a typed code. False if it isn't a code of this home network. Online: the pasted host code, false if it isn't taken (paste_why).
func join(code: String) -> bool:
	if lan != null and _role == "join" and lan.online != null:
		return lan.joinOnline(code, _now())
	return lan != null and _role == "join" and lan.join(code)


## Online, the host: the friend's pasted reply. False if it isn't taken (paste_why).
func reply(code: String) -> bool:
	return lan != null and _role == "host" and lan.replyOnline(code, _now())


## Why the last paste wasn't taken: code_bad (not a whole code from this game), code_kind (the other player's kind: each pastes the other's),
## version (another version of the game) or code_old (a reply made for an earlier code); "" when it was.
func paste_why() -> String:
	return lan.pasteWhy() if lan != null else ""


## Whether this copy can play online: a check's stand-in, or the WebRTC add-on loaded; never in a browser (ADR 0016).
func online_available() -> bool:
	return rtcFn.is_valid() or NetWebRtc.available()


## Whether this copy can play on the home network: switched on (lanOn), and not in a browser, which can't open the game's UDP port or hear the home network's
## broadcast. A web build is a test tool only (ADR 0016) and offers neither this nor Online.
func lan_available() -> bool:
	return lanOn and not NetWebRtc.isWeb()


func _rtc():
	if rtcFn.is_valid():
		return rtcFn.call()
	return NetWebRtc.new() if NetWebRtc.available() else null


func accept_warning() -> void:
	if lan != null:
		lan.accept_warning()


## The match-over card (docs/net/lan-v1.md). play_again is ready: both must press it. ground: "new", "fresh" or "kept" ("" leaves what set_ground set); only the host's is played.
func play_again(ground: String = "") -> void:
	if lan != null:
		lan.play_again(ground)


## The fighter this PC's player takes into the next match ("" keeps theirs), until the press.
func set_fighter(id: String) -> void:
	if lan != null:
		lan.set_fighter(id)


## The host's ground as their card moves, so the friend can read it before pressing.
func set_ground(word: String) -> void:
	if lan != null:
		lan.set_ground(word)


func ground() -> String:
	return lan.ground() if lan != null else "new"


func friend_fighter() -> String:
	return lan.friendFighter() if lan != null else ""


func friend_ready() -> bool:
	return lan != null and lan.friendReady()


## The fighters of the match on screen, [the host's, the friend's]; [] with no link.
func fighters() -> Array:
	return lan.fighters() if lan != null else []


## Whether the match now on swapped the two fighters because both players wanted one: each screen says so.
func swapped() -> bool:
	return lan != null and lan.swapped


## Where this copy's match files and reports are (NetLan.savedDir): for the report's zip and the game's own saves.
func saved_dir() -> String:
	return saveDir if saveDir != "" else NetLan.savedDir()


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
	if _building and _hostDrops() != _drops and not dropBlind:
		_dropped()
		return
	if not _startReq.is_empty():
		var r: Array = _startReq
		_startReq = []
		_building = true
		game.lan_start(r[0], r[1], r[2], lan.hubSlot)
		lan.logControls()   # which pad was picked, before anything is pressed
		_drops = _hostDrops()
	if _building and not bool(game.lan_building()):
		_building = false
	if game.host.lan == lan:
		lan.poll(now)   # the game's ticks run the link; the frame's discovery, after-match and states (and a rematch's build)
		if lan != null:
			_dress()
		return
	if _role == "host":
		lan.poll(now)   # discovery and host_waiting while its match is built
		if not _building and lan.failed == "":
			game.host.lan = lan   # built: from now its ticks go through the link, so none runs before the friend's
	else:
		lan.pump(now)   # the call, the host's offer, this PC's build of it and the warning
		if lan.adoptBuilt() and not _building:
			game.host.lan = lan


## The game dropped the build this link asked for (Back on the loading screen): the match loaded there is not it, so nothing of it is handed to the link. The friend, if there is a link to
## them, is told (the pause menu's bye), and this Host or Join is over.
func _dropped() -> void:
	_startReq = []
	_building = false
	if lan.net != null:
		leave()
	else:
		cancel()


func _hostDrops() -> int:
	var n = game.host.get("load_drops")
	return 0 if n == null else int(n)


## The fighters wear the two players' aura picks (Legal RL-431). The game dresses them as a match is built (main._wear_auras), but a network match is built before this link is the game's
## (host.lan is set after), so there this PC's slot reads 0 and the friend's pick none: a joining PC's own pick landed on the host's fighter, and neither PC showed the friend's. So dress them
## again once the link is the game's, and when the friend's hello with their pick comes in. Drawn only: never the sim's.
func _dress() -> void:
	if not game.has_method("_wear_auras"):
		return
	var theirs = lan.peerAura()
	var look: String = "%d %s" % [lan.localSlot(), "-" if theirs == null else str(theirs)]
	if look == _dressed:
		return
	_dressed = look
	game.call("_take_off_auras")
	game.call("_wear_auras")


func _newLan() -> NetLan:
	var l := NetLan.new(game.host, {})
	l.sayTitle = false
	l.reportBanner = false   # UI's report-this shows its own notice
	l.saveDir = saveDir
	l.mirrorOk = UiModes.mirror_ok()
	var dir: String = saved_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	l.args["lan-log"] = dir.path_join("lan-log.txt")   # the LAN log in the saved folder, which the one-press report zip carries: a failure before a match leaves no match file
	l.openFn = openFn
	l.clock = clock if clock.is_valid() else Callable()
	l.onNetState = func(s: Dictionary) -> void:
		if onState.is_valid():
			onState.call(s)
	l.adoptFn = func(sd: int, ai: Dictionary, su: Dictionary) -> void:
		_startReq = [sd, ai.duplicate(true), su.duplicate(true)]   # started on the next poll, outside the game's tick
	l.assistsFn = func(slot: int) -> Variant:   # this PC's player's Simple layout helps, as the input hub reads the seat's device (SimInputHub.setup)
		var hub = game.host.get("hub")
		return hub.setup()["assists"][slot] if hub != null and slot >= 0 and slot < 2 else null
	l.pushFn = func(slot: int) -> Variant:   # player one's choice (the one player on this PC), for the device their seat holds (SimInputHub.push_mode_of)
		var hub = game.host.get("hub")
		return hub.push_mode_of(0, str(hub.slot_device[slot])) if hub != null and hub.has_method("push_mode_of") and slot >= 0 and slot < 2 else null
	l.buildingFn = func() -> bool: return not _startReq.is_empty() or _building
	l.auraFn = func() -> Dictionary: return _myAura()
	l.auraCleanFn = func(d) -> Dictionary: return UiAura.clean(d)   # whatever the friend sent, never trusted (NP-02)
	l.buildProgressFn = func() -> float: return float(game.lan_build_progress()) if game.has_method("lan_build_progress") else -1.0   # 0 to 1 while it builds (main.gd); -1 from a game that can't say
	l.perfFn = func() -> Dictionary: return game.perf_block() if game.has_method("perf_block") else {}   # the report's frame times (main.gd)
	l.mayPlayFn = func() -> bool: return bool(game.lan_reduced())
	return l


## This PC's player's aura for the hello, cleaned: the game's own (lan_aura, a check's stand-in), else its HUD's pick (UiHud.aura_of; {} with
## the aura_pick switch off: the fighter's own glow).
func _myAura() -> Dictionary:
	if game.has_method("lan_aura"):
		return UiAura.clean(game.lan_aura())
	var h = game.get("ui_hud")
	if h != null and h.has_method("aura_of"):
		return UiAura.clean(h.aura_of(0))
	return {}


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
	_dressed = ""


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
