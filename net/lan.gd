class_name NetLan
extends RefCounted
## A match between two PCs on a home network (docs/net/lan-v1.md): the game's own loop steps the sim through a NetHost, and the local pad is the host's "bot". Private builds only: the public desktop
## builds exclude net/ (Legal RL-204), and net/tools/lan_kit.mjs patches the two lines that call this into a scratch copy.
## SimHost.tick calls tick(the intent of the fighter this PC plays, `local`) once a fixed tick, where it would call SimCore.step, and treats the answer the same way: true means the press went, so the hub may forget it.
## The window's title says how it's going. A small log goes to --lan-log.
## --lan-2v2: two fights on one line with a player in each and the computer as each one's opponent (docs/net/two-v-two-lan.md, step 3). Each PC keeps its own fight in S's fields between ticks, so to the
## game it's a 1v1 against the computer: the hub's first slot, its camera, its HUD and its drawing. The step puts fight 0 in place itself, and the hash and digest leave S holding the fight they found
## (Simulation's cross-fights). The other fight's events stay in its record until its next tick, as the sim leaves them, for the picture to draw (the session keeps a re-run's out).
## A trade (SimStage.trade) can move this PC's player into the other fight, or to the other place in a pair: S then holds the fight he's in, and the pad moves to his place in the hub.
## With hits across fights, a KO puts a fighter out and the match goes on until a team has nobody standing (SimCore.ended): a PC whose player is out shows his partner's fight, once the camera's
## KO close-up has played on his own: PARTNER_TICKS sim ticks after the tick on which his fight's KO clock first reads PARTNER_AT (Camera).
## The view: S holds this PC's fight whenever the game can draw it. Every tick leaves it there, a pause leaves it there (a pause's rollback re-runs ticks, and a step leaves fight 0), and so does the
## end of every frame (view(), which the kit's SimHost calls). A change of the view, and S found holding another fight at the start of a tick, each get a line in the log, with the tick and why.
## On a LAN (docs/net/two-v-two-lan.md, Orb's first 2v2 together): a PC runs at most LAN_AHEAD ticks past what the other has confirmed, time sync's waits come a frame or two at a time, and a
## snapshot is taken every SAVE_EVERY predicted ticks. When the link closes, or nothing comes from the other PC for DROP_MS, its seat goes to the computer
## (NetSession.dropSlot) and the match goes on; the title, the log and a banner in the game say so (the audit's F-10). In a Pile-On the director empties
## a computer's seat instead, so the fighter leaves the field (sim/director/horde.gd _seats), and the words say this player plays on alone.
## The match is saved (the EP's brief after Orb's lost seed-77 match): at "The match is over", on entering a pause, when the window closes (the kit)
## and on a report (report()), each PC writes lan-<commit8>-<main|old>-<yyyymmdd-hhmmss>-<reason>.json to "saved" beside the game (savedDir; a Mac: the data folder) (--lan-save=DIR for
## tests), in the shape of the page's black box:
## {kind "orb-lan-match", pc, slot, mode, build, reason, savedAt, tick, marks, frames, net, replay}. The replay is SimReplay's, of every player's confirmed
## inputs, with the gameplay hash at each final checkpoint and, when the confirmed tick is the present, the final hash: it plays back on the folder's tree.
## Every ten seconds the log says how the frames went: the worst, those over 50 and 100 ms, the ticks the game loop dropped, the most re-run.

const PORT: int = 47100
const SEED: int = 77            # the kit's own match; a host offers its match (seed, AI flags, setup) to a joiner that adopts (shareMatch)
## The energy model on for the LAN as the page has it (its setup word, sim/core/power.gd: the data stays off), with the page's launch travel of 1.5 (the stand-in's
## pre-play review, 2026-11-08: launches at top power outrun the camera at the data's 2.0), and the dash at any range ("dash": Simulation's power-dash, Game
## Design's overnight ruling (c); a sim without it ignores the word). Both PCs read the same setup, and the match key holds it.
const SETUP: Dictionary = {"v2": [true, true], "assists": [[], []], "planet": 7, "touch": 3, "planetGen": 3, "intro": false, "power": true, "travel": 1.5, "dash": true, "slip": true, "horde": false}   # every key the hub's own setup has, so a saved layout can't make two PCs differ
const AI: Dictionary = {"p1": false, "p2": false}
const SETUP2X: Dictionary = {"v2": [true, true, true, true], "assists": [[], [], [], []], "planet": 7, "touch": 3, "planetGen": 3, "intro": false, "power": true, "travel": 1.5, "dash": true, "slip": true, "fights": 2, "cross": true, "outside": true, "horde": false}   # --lan-2v2-together: hits across the two fights (sim/core/cross.gd) and Encounter's blows from outside (Simulation's per-setup key, S.stage.outside), a team against a team
const SETUP2: Dictionary = {"v2": [true, true, true, true], "assists": [[], [], [], []], "planet": 7, "touch": 3, "planetGen": 3, "intro": false, "power": true, "travel": 1.5, "dash": true, "slip": true, "fights": 2, "horde": false}   # --lan-2v2. Both two-fight setups name "horde": false: the horde has no two-fight form, and SimCore.newMatch reads a setup with no "horde" as the horde switch (data/fight/horde.json), so in a build with it on they would ask for one
const AI2: Dictionary = {"p1": false, "p2": true, "p3": false, "p4": true}
const SLOTS2: Array = [0, 2]   # the sim's slot each PC's player plays
const FOREVER: int = 1 << 30
const REMATCH_GIVE_UP_MS: float = 120000.0   # a rematch's joiner waits this long on its new handshake, and an online joiner once it is connected, past the 15 s of a first call: the host's match can take far longer to build than the joiner's own, in one step with no frame in it
const REDIAL_MS: float = 3000.0   # a call with no answer yet starts again this often, so the two PCs can press Start in any order, however far apart
const LAN_AHEAD: int = 8         # ticks a PC may run past what the other has confirmed (NetSession.maxAhead is 20). On a LAN, past 133 ms the other PC has stalled, not the link, and holding costs
                                 # less than re-running 20 ticks of two fights afterwards (measured: 45 ms against 19 for 8, this PC; the old PC 2.2 times that)
const SYNC_MAX_WAIT: int = 2     # time sync's most frames in one wait (NetTimeSync.maxWait is 8): catching up is a skipped tick or two, not a hold
const SYNC_EVERY: int = 10       # ... and how often it may decide (30)
const SAVE_EVERY: int = 2        # a snapshot every second predicted tick (NetSession.saveEvery is 1): a re-run tick is its step and half a save
const HOLD_PATH: String = "res://data/net/lan.json"   # holdSooner: a lower LAN_AHEAD on a near line (aheadFor)
static var holdForce: int = -1   # the trial setup and checks only: holdSooner 1 on, 0 off, -1 the data's
static var _hold = null          # the data's holdSooner block, once read
const PARTNER_AT: float = 1.8    # his fight's KO clock when the camera's KO close-up has played (CamParams.WRECK_AT; the clock runs slowed through the KO's slow motion)...
const PARTNER_TICKS: int = 2     # ... and a PC whose player is out shows his partner's fight this many sim ticks after the tick it first reads that (Camera). The kit sets partnerAt from CamParams
const DROP_MS: float = 8000.0    # nothing from the other PC this long: it's gone (a paused one keeps sending; its worst hitch is a fraction of a second)
const NOTICE_EVERY: float = 2500.0   # the banner again this often...
const NOTICE_FOR: float = 15000.0    # ... for this long after the drop
const SAVE_DIR: String = "saved"   # what Orb drops into homework: beside the game, and on a Mac in the game's own data folder (savedDir)
const SLOW_KEEP: int = 4000         # slow frames a save lists, at most
const SLOW_MS: Array = [50.0, 100.0]   # a frame over these is counted in the log; past the second the game loop drops time (SimHost.advance: acc += min(0.1, frame))

var gameHost   # SimHost, or a test's stand-in with S and setup_used
var args: Dictionary
var net: NetHost = null
var pad := Pad.new()
var local: int = 0
var two: bool = false         # --lan-2v2 or --lan-2v2-together
var hubSlot: int = 0          # which of the hub's slots this PC's pad is, and which fighter it plays in the fight in S's fields
var entered: bool = true      # tests only: off for the negative control (S is left holding whatever fight the step left, not this PC's player's)
var watchPartner: bool = true # tests only: off for the negative control (a PC whose player is out keeps showing his finished fight)
var failed: String = ""
var clock: Callable   # tests only: () -> float, ms; the wall clock otherwise
var sayTitle: bool = true
var freezeRule: bool = true   # tests only: off for the negative control
var keepOut: bool = true      # tests only: off for the negative control
var peer: NetHost = null      # --lan-loop: the other PC, in this process, on a state of its own
var peerS: SimState = null
var seed: int = SEED            # this PC's match's seed: SEED, or the host's once adopted
var matchAi: Dictionary = {}    # the host's AI flags once adopted ({}: aiFor(args))
var adoptOffers: bool = false   # a joiner that builds its match from the host's offer (PROTO 10); lan_check's rows, and the game's Join card later
var wantAgain: bool = false     # this PC's player pressed Play again (play_again); taken back if the end it was pressed on is (_afterMatch)
static var againLoose: bool = false   # tests only: Play again, and the match saved as over, as before 2026-12-13: on any end, one still a guess too (lan_check's control)
var rematches: int = 0          # the matches played after the first on this link (each a new handshake round)
var nextPick: String = ""       # the fighter this PC's card holds for the next match (set_fighter; "": the one they have)
var nextGround: String = ""     # ... and the ground, the host's word counting (set_ground, play_again): "" or "new" a new seed and planet, "fresh" the last start again made whole,
                                # "kept" (the damage kept: not built yet, plays as "fresh")
var _carded: bool = false       # this PC's card has set something since the last match: told to the other PC while the card is up
var _cardK: int = 0             # ... each telling numbered, so a late one is dropped
var _sameStart: bool = false    # the match now on was built as the last start again
var swapped: bool = false       # the match now on was made by a swap: both players wanted one fighter (UI says so on both)
var mirrorOk: bool = false      # two players may take one fighter (NetLanLink: UI's mirror_pick)
var _said: Dictionary = {}      # the choice the last "again" carried, said again with it
static var sameBlind: bool = false   # tests only: the same start ignored (lan_check's control: a new seed and planet must then be drawn)
var sendAgain: bool = true      # tests only: false sends no "again" (lan_check: a lost one; the other PC's next-round hello must start the rematch)
var _byeLeft: int = -1          # frames left to say bye before closing (leave)
const BYE_FRAMES: int = 30
var adoptFn: Callable           # (seed, ai, setup) -> void: the game's own match start for an adopted match, when it has one (its view); none: the sim's newMatch on gameHost.S
var auraFn: Callable            # () -> Dictionary: this PC's player's aura, cleaned (NetLanLink: UI's UiAura), sent in every hello of this link (NP-02)
var auraCleanFn: Callable       # (Variant) -> Dictionary: makes whatever the friend sent a look that can be worn (UiAura.clean); without one, nothing they sent is used
var buildProgressFn: Callable   # () -> float: how far the game's build of a match has got, 0 to 1, or -1 when it can't say (NetLanLink; the planet's load)
var perfFn: Callable            # () -> Dictionary: the game's frame times for a saved file (docs/perf/report-frames-spec.md), copies of its arrays; {} when it keeps none (NetLanLink)
var _atCounts: Vector2i = Vector2i.ZERO   # frameCounts' totals at its last call: ticks run again, ticks held back
var buildingFn: Callable        # () -> bool: the game is still building the match adoptFn started (its planet loads over frames; NetLanLink). The match key and the world are
                                # taken, and a rematch's link opened, once it says false; none: adoptFn builds at once
var openFn: Callable            # (host: bool, addr: String) -> NetTransport, null if it can't open: a check's in-memory link (lan_cards_check); none: ENet on the port
var mayPlayFn: Callable         # () -> bool: this PC shows the match with Reduce flashing on and locked (Legal RL-362; the game's, through NetLanLink).
                                # While false no match starts: the handshake holds (NetHandshake.blocked). None: no gate (the checks' other rows)
var assistsFn: Callable         # (hub slot) -> Variant: the automatic helps this PC's player plays with, names (a Simple layout's auto burst and auto special), or null when it can't say (NetLanLink)
var pushFn: Callable            # (hub slot) -> Variant: how this PC's player pushes in a beam struggle, "face" or "stick", or null when it can't say (NetLanLink)
static var rfBlind: bool = false   # tests only: the gate ignored (lan_check's control: a PC with Reduce flashing off must then start)
var _adoptPending: bool = false # the host's match is being built here (UI's join_building)
const LOST: String = "the link to the other PC was lost before the match began"   # the title's "Couldn't start: ..." (no code, no address: RL-338)
var lost: bool = false          # the link to the friend closed before the match began, after it was heard (_checkLost): "failed", "lost", and no more calls
var _rematchPending: bool = false   # the next match is being built here: no tick runs until it is, then its link opens (_rematchOpen)
var _startOwed: bool = false      # a rematch's link is open and UI hasn't heard "starting" for it yet: it closes the match-over card on that
static var rematchWaitOld: bool = false   # tests only: a joiner's 15 s runs from its first call through a rematch, as on 09f9b7992 (lan_check's and lan_cards_check's control)
static var onlineWaitOld: bool = false   # tests only: online as before: a host still building says nothing, and the joiner gives up joinGiveUpMs after connecting (lan_cards_check's control)
var _saidAt: float = -1.0       # an online host whose link isn't open yet: when it last said it is building (_sayBuilding)
static var byeIsLeft: bool = false   # tests only: a friend who quits mid-match reads friend_left, so no line says it (lan_cards_check's control)
static var againOnce: bool = false     # tests only: "again" is not said again once this PC has moved on (lan_check's and lan_cards_check's control)
static var rematchMeasures: bool = false   # tests only: a rematch measures the link again (lan_check's control)
static var adoptKeeps: bool = false   # tests only: a joiner that answers the offer but keeps its own match (lan_check's negative control: it must be refused)
var _state: String = ""
var _logAt: float = 0.0
var _logTick: int = -1
var _addr: String = ""
var _dialAt: float = -1.0
var redials: int = 0
var partnerAt: float = PARTNER_AT
var _koSeen: Dictionary = {}   # fight -> the session's frame after the tick on which its KO clock first read partnerAt (what this PC shows, not the sim's)
var dropAfter: float = DROP_MS
var desyncReport: String = ""   # the report saved by itself when the two PCs stopped agreeing (_onOutOfStep): its file's name, or ""
const SILENT_MS: float = 3000.0   # nothing from the other PC this long: "silent" (UI's "Waiting for your friend"); it is gone at dropAfter
const PRE_MATCH: Array = ["host_waiting", "host_ready", "join_calling", "join_building", "join_warning", "join_ready"]
var onNetState: Callable          # (Dictionary) -> void: UI's net_state stream (docs/ui/lan-cards.md section 8), at every change
var stateLog: Array = []          # every net_state this PC raised, in order (the LAN log has each one's name, never its match or a code)
var needWarning: bool = false     # a joining PC holds its hello until accept_warning() (Legal: the warning before ready); the game's Join card sets it
var joinGiveUpMs: float = 0.0     # a joiner that has heard nothing this long fails "no_answer" (the plan's 15 s, once the Join card lists answering hosts); 0: it calls on, as the kit's does
static var statesOff: bool = false   # tests only: no net_state at all (lan_check's control)
var _ns: Dictionary = {}
var _cancelled: bool = false
var _openAt: float = -1.0
var _noAnswer: bool = false
var disc: NetDiscovery = null   # step 4: finding a game by its code (host, find, join); null in the kit, which dials an address
var joinCode: String = ""       # the code this PC is calling: in memory and on screen only, never in the log (Legal RL-338)
var saveOff: bool = false       # Tools' capture (capture()): no match file, no report, and no checkpoint hash kept (so none runs on a worker thread)
static var captureWhy: String = ""   # why the last capture() made nothing ("" when it made one)
var online: NetOnline = null    # online play (docs/net/plans/online-webrtc.md): the code swap in place of discovery and the dial; its link is the game link
static var desyncSaves: bool = true   # tests only: false saves nothing when the PCs stop agreeing (lan_check's control)
static var listenEarly: bool = true   # tests only: false opens a host's link on its first tick only, as before 2026-12-10 (lan_cards_check's control: a host held at its card never answers)
static var quietBefore: bool = true   # tests only: false puts back the pause before a match's first tick as it was before 2026-12-10: a held PC says it's paused, and a pause
                                      # heard then counts and is kept into the match (the control: two PCs held at their cards wait on each other)
var handOver: bool = true     # tests only: off for the negative control (a gone PC freezes the match)
var droppedAt: int = -1        # the tick from which the computer plays the other PC's seat
var _goneDown: bool = false  # this PC's Pile-On seat was not up when the other PC went, so the run ends
var notices: int = 0           # banners shown about it
var _droppedMs: float = -1.0
var saveDir: String = ""       # --lan-save=DIR, else savedDir()
var marks: Array = []          # this match's reports: {tick, kind, tag, note, at}
var slowFrames: Array = []     # [tick, ms] of the frames over SLOW_MS[0]
var saves: Array = []          # the files written
var saveAt: int = -1           # tests: --lan-save-at=T saves once at tick T ("test")
var pressAt: int = -1          # tests: --lan-press-f9-at=T sends a real F9 press (down and up) at tick T, through the game's own input
var reportBanner: bool = true  # the game's own notice of a report; off when UI's report-this shows its own (the kit)
var _savedOver: bool = false
var _pauseSaved: bool = false
var _pauseFrames: int = 0       # paused frames so far in this pause: its file waits for the card to be on the screen
var cardsTold: bool = false     # the HUD says when a card is up (cardUp): the match-over file then waits for its card
var _overFrames: int = 0        # frames since the end was sure, with no card yet
const PAUSE_CARD_FRAMES := 3
const OVER_CARD_FRAMES := 1200  # a card that never comes (another screen over it) does not keep the file from being written
var _noticeMs: float = -1.0
var followInIdle: bool = true # tests only: off for the negative control (a pause's rollback leaves S holding fight 0)
var viewFight: int = -1        # the fight the last tick, pause or frame end left in S: what the game draws
var viewChanges: int = 0       # the view's own changes: his player out, or his body moved to the other fight
var viewMoves: int = 0         # S found holding another fight than viewFight at the start of a tick: something between ticks moved it (never expected)
var ownLiveWrong: int = 0      # ticks that ended with S off his player's fight while that player stands (never expected)
var _viewWas: int = -1
var _ownFightWas: int = -1
var _lastTickAt: float = -1.0
var _fr: Dictionary = {}       # this log line's frames: worst gap between ticks, slow frames, dropped ticks, re-runs, waits, stalls


## The local player's intent for the next tick, as NetHost's bot reads it.
class Pad extends NetBot:
	var packed: int = 0

	func _init() -> void:
		super(0, 0)

	func next() -> int:
		return packed


func _init(gameHost_, args_: Dictionary) -> void:
	gameHost = gameHost_
	args = args_
	local = 1 if args.has("lan-join") or String(args.get("lan-as", "0")) == "1" else 0
	two = args.has("lan-2v2") or args.has("lan-2v2-together")
	hubSlot = 0 if two else local
	saveDir = String(args.get("lan-save", ""))
	saveAt = int(args.get("lan-save-at", -1))
	pressAt = int(args.get("lan-press-f9-at", -1))


## Whether the sim carries a setup's "outside" into the match (Simulation's per-setup key, S.stage.outside). Until it does, the checks force the blows from outside on for the together setup.
## Where match files, reports and the LAN log go: "saved" beside the program, where a player finds it, and on a Mac in the game's own data folder, since the program there is inside
## an app that must not be written to (and a downloaded one may run from a read-only copy).
static func savedDirFor(os: String, exeDir: String, userDir: String) -> String:
	return (userDir if os == "macOS" else exeDir).path_join(SAVE_DIR)


static func savedDir() -> String:
	return savedDirFor(OS.get_name(), OS.get_executable_path().get_base_dir(), OS.get_user_data_dir())


## The match a setup makes, in the card's words, as SimCore.newMatch reads it: a setup that names no "horde" follows the data's switch.
static func modeOf(su: Dictionary) -> String:
	return "pile_on" if su.get("horde", SimHorde.enabled()) == true else "duel"


## The host's setup as it is sent. The host's pick is read here (UI's cfg "net_mode": "duel" or "pile_on"; absent, a Pile-On): main.gd composes a Pile-On wherever the game has
## one, and a match against each other says "horde": false instead. Such a match takes none of a Pile-On's own keys, which the menu's last solo Start may have left in the setup.
static func picked(su: Dictionary, cfg: Dictionary) -> Dictionary:
	if str(cfg.get("net_mode", "pile_on")) == "duel":
		su["horde"] = false
	if su.get("horde") == false:
		su.erase("waves")
		su.erase("pace")
	return su


## The host's planet was the data's random draw (world.json random) and not a pick: marked in its setup, so the next match on this link draws again. A menu with a ground row
## (cfg "ground") sends the planet it drew along with the ground: on "surprise" that is still a draw, and a kind of ground picked by hand keeps its planet.
static func marked(su: Dictionary, cfg: Dictionary) -> Dictionary:
	var ground: String = str(cfg.get("ground", ""))
	var drawn: bool = not cfg.has("planet") if ground == "" else ground == "surprise"
	if drawn and WorldDefault.planetDefault() and WorldDefault.K_RANDOM:
		su["redraw"] = true
	return su


## A marked setup's next match: the planet and the touch drawn from that match's own seed, with that planet's baked start, as main.gd composes a first match. Both PCs
## do it from the same seed, so the joining PC builds once, and the host's offer still has the last word: a joiner whose setup differs builds the host's. The planet just
## played is never drawn again (World's rule, as WorldDefault.unlike keeps it for the host's own seeds): while a seed draws it, the next of a chain off the match's seed is
## asked, the same sum on both PCs. The match keeps its own seed; only the draw moves along.
static func redraw(su: Dictionary, matchSeed: int) -> Dictionary:
	if su.get("redraw") != true:
		return su
	var last: int = int(su.get("planet", -1))
	var sd: int = matchSeed
	var d: Array = WorldDefault.draw(sd)
	for _i in 32:   # a pool that holds nothing else keeps it
		if int(d[0]) != last:
			break
		sd = SimRng.deriveSeed(sd, "redraw")
		d = WorldDefault.draw(sd)
	su["planet"] = int(d[0])
	su["touch"] = int(d[1])
	su.erase("arena")
	su.erase("startHeight")   # the last start's height goes with its ground: whatever deals the next one sets it
	su.erase("startKind")   # the card's word for the last planet's ground
	var st: Dictionary = WorldStarts.again(su, matchSeed)   # the baked ground, or with many starts on the next card's start
	if not st.is_empty():
		su["arena"] = st.arena
		if st.has("card"):   # a town or sky card keeps a Pile-On where it is; a ground card leaves it to go to town as usual
			su.erase("startPicked")
			if st.card != "ground":
				su["startPicked"] = true
		if st.has("startHeight"):
			su["startHeight"] = st.startHeight
	return su


static func outsideKeyed() -> bool:
	return SimState.Stage.new().get("outside") != null


static func setupFor(args_: Dictionary) -> Dictionary:
	return SETUP2X if args_.has("lan-2v2-together") else (SETUP2 if args_.has("lan-2v2") else SETUP)


static func aiFor(args_: Dictionary) -> Dictionary:
	return AI2 if args_.has("lan-2v2") or args_.has("lan-2v2-together") else AI


## One fixed tick. True if the session took this intent and any press in it went.
func tick(i: SimIntent) -> bool:
	_adoptDone()
	if _adoptPending or _rematchPending:
		return false   # the match is being built: no tick runs on the one before it
	if i == null:   # the hub's slot holds the computer for a moment (a trade, before the pad moves)
		i = SimIntent.new()
	if net == null and failed == "" and (online == null or online.isOpen()):
		_open()
	if net == null:
		if online != null and failed == "":
			return false   # online: no tick until the friend's game has connected (the swap goes on in poll)
		_say("Couldn't connect: " + failed)
		_emitState(-1.0)
		return false
	logControls()
	_gate()
	var held: bool = freezeRule and net.session != null and _frozenPast(gameHost.S, net.session.delay)
	var send: SimIntent = _heldOnly(i) if held else i
	pad.packed = SimIntent.pack(send)
	pad.word = SimIntent.pack2(send) if SimInputData.right_stick_on() else 0
	var before: int = net.session.frame if net.session != null else -1
	var now: float = clock.call() if clock.is_valid() else float(Time.get_ticks_usec()) / 1000.0
	_keepCalling(now)
	var S: SimState = gameHost.S
	_frame(now)
	if two and entered and viewFight >= 0 and S.stage != null and S.stage.cur != viewFight:
		viewMoves += 1
		_note("S held fight %d at the start of a tick, the last left fight %d: something between ticks moved it" % [S.stage.cur, viewFight])
	var re0: int = net.session.resimTicks if net.session != null else 0
	net.frame(now, FOREVER)
	if net.session != null:
		_fr["most"] = maxi(int(_fr.get("most", 0)), net.session.resimTicks - re0)
	_checkDrop(now)
	if two and entered:
		_follow(S)
		var own: int = NetSession.slotNow(S, SLOTS2[local])
		if not bodyAt(S, own).out and S.stage.cur != own / 2:
			ownLiveWrong += 1
	_notice(now, S)
	_pauseSaved = false
	_pauseFrames = 0
	if not saveOff and net.session != null:
		_listPresses(net.session, net.session.finalTo)   # a tick or two a frame, so that no save has the whole match to read
		_header()                                        # ... and its header, once
	if pressAt >= 0 and net.session != null and net.session.frame >= pressAt:
		pressAt = -1
		for down in [true, false]:
			var ev := InputEventKey.new()
			ev.keycode = KEY_F9
			ev.pressed = down
			Input.parse_input_event(ev)
	if saveAt >= 0 and net.session != null and net.session.frame >= saveAt:
		saveAt = -1
		save("test")
	if peer != null:
		peer.frame(now, FOREVER)
	_report(now)
	return net.session != null and net.session.frame > before and not held


## The body in a slot of a two-fight match: fight i's pair are slots 2i and 2i + 1.
static func bodyAt(S: SimState, slot: int):
	var i: int = slot / 2
	return (S.fighters if i == S.stage.cur else S.stage.fights[i].fighters)[slot % 2]


## The slot whose fight this PC shows: its player's, or, once he's out, his partner's (the other PC's player) while the partner stands.
func viewSlot(S: SimState) -> int:
	var at: int = NetSession.slotNow(S, SLOTS2[local])
	if watchPartner and bodyAt(S, at).out and _closeUpDone(S, at / 2):
		var mate: int = NetSession.slotNow(S, SLOTS2[1 - local])
		if not bodyAt(S, mate).out:
			return mate
	return at


## Fight i's game: S's own for the fight in S, its record's for another.
static func gameOf(S: SimState, i: int):
	return S.game if i == S.stage.cur else S.stage.fights[i].game


## The camera's close-up of his fight's KO has played, and PARTNER_TICKS sim ticks have run since the tick its KO clock first read partnerAt (or
## there's no KO to wait for). Read after every tick, so the first frame it reads it is that tick's; a rollback that takes the KO back forgets it.
func _closeUpDone(S: SimState, i: int) -> bool:
	var g = gameOf(S, i)
	if g == null or g.ko == null:
		_koSeen.erase(i)
		return true
	if float(g.koT) < partnerAt:
		_koSeen.erase(i)
		return false
	var f: int = net.session.frame if net != null and net.session != null else 0
	if not _koSeen.has(i):
		_koSeen[i] = f
	return f - int(_koSeen[i]) >= PARTNER_TICKS


## With two fights: S holds the fight this PC shows, and the hub's pad is its player's place in it.
func _follow(S: SimState) -> void:
	var at: int = viewSlot(S)
	var own: int = NetSession.slotNow(S, SLOTS2[local])
	if _viewWas >= 0 and at / 2 != _viewWas:
		viewChanges += 1
		var why: String = "his player is out: his partner's fight" if at != own else ("his player's body moved to the other fight (a rejoin or a trade)" if own / 2 != _ownFightWas else "his player's own fight")
		_note("view: fight %d to fight %d, %s" % [_viewWas, at / 2, why])
	_viewWas = at / 2
	_ownFightWas = own / 2
	SimStage.enter(S, at / 2)
	viewFight = at / 2
	if at != NetSession.slotNow(S, SLOTS2[local]):
		return   # his partner's fight: the pad stays where it was, and what it sends goes to his own body, which is out
	if at % 2 != hubSlot:
		var hub = gameHost.get("hub")
		if hub != null:
			moveHub(hub, hubSlot, at % 2)
		hubSlot = at % 2


## The pad in the hub's slot `from` goes to slot `to`, as the joiner's does at the start.
static func moveHub(hub, from: int, to: int) -> void:
	hub.slot_device[to] = hub.slot_device[from]
	hub.slot_pad[to] = hub.slot_pad[from]
	hub.claimed[to] = hub.claimed[from]
	hub.slot_device[from] = "kb"
	hub.slot_pad[from] = -1
	hub.claimed[from] = false


## The partner inset's moments (net/moments.gd; Game Design's rulings-2026-12-20 section 8): what NetMoments.keep kept of each tick that became
## final since the last call, oldest first, so a moment the game drew on a guess that a late input took back never comes out; [] with no match.
func moments() -> Array:
	return net.session.takeKept() if net != null and net.session != null else []


## What the session needs from here, set as it starts.
func setUp(sess: NetSession) -> void:
	sess.keepFn = NetMoments.keep   # each tick's moments, as the tick finally ran (moments)
	_setSettings()   # before the first tick, and before anything is saved
	if quietBefore:
		net.remotePaused = false   # (NetHost starts the session, then calls this) a pause heard before this match began was the other PC's card, or the last match on this link
	sess.presentOut = keepOut
	tune(sess, net)
	sess.hashChecks = not saveOff   # a saved match's checkpoints (a capture saves none)
	sess.onDesync = _sessionDesync
	sess.logRollbacks = true
	if two:
		sess.slotOf = SLOTS2
	if args.has("lan-ai"):
		net.bot = NetAiDriver.new(local, seed, sess)   # Tools' capture: this side's fighter is the game's AI, sent as presses


## The LAN's session and time sync (LAN_AHEAD or aheadFor's lower one, SAVE_EVERY, SYNC_MAX_WAIT, SYNC_EVERY): neither changes what the sim does, only when a PC waits and what a rollback costs.
static func tune(sess: NetSession, host: NetHost) -> void:
	sess.maxAhead = aheadFor(float(host.hs.mine.get("highMs", -1.0)) if host != null else -1.0)
	sess.lateCues = lateWarnings()
	sess.saveEvery = SAVE_EVERY
	if host != null:
		host.sync.maxWait = SYNC_MAX_WAIT
		host.sync.every = SYNC_EVERY


## The ticks a PC may run past what the other has confirmed, for the round trip it measured at connect (ms: the high one the input
## wait is chosen from, NetDelay's highMs; below 0: none measured). LAN_AHEAD, or with data/net/lan.json holdSooner on, nearAhead on
## a line of nearRttMs or less: a hitch on the other PC then costs a short hold in place of a long re-run. Each PC's own: no sim
## state, not in the match key.
static func aheadFor(highMs: float) -> int:
	var d: Dictionary = holdSooner()
	var on: bool = d.get("enabled", false) == true if holdForce < 0 else holdForce == 1
	if on and highMs >= 0.0 and highMs <= float(d.get("nearRttMs", -1.0)):
		return clampi(int(d.get("nearAhead", LAN_AHEAD)), 1, LAN_AHEAD)
	return LAN_AHEAD


## The warning cues a re-run may still hand to the game (NetSession.lateCues): data/net/lan.json's lateWarnings; [] off.
static var lateForce: int = -1   # tests: 1 on, 0 off, -1 as the data
static var _lateData = null


static func lateWarnings() -> Array:
	if _lateData == null:
		var j = JSON.parse_string(FileAccess.get_file_as_string(HOLD_PATH)) if FileAccess.file_exists(HOLD_PATH) else null
		_lateData = j.lateWarnings if j is Dictionary and j.get("lateWarnings") is Dictionary else {}
	var on: bool = _lateData.get("enabled", false) == true if lateForce < 0 else lateForce == 1
	return _lateData.get("cues", []) if on else []


## data/net/lan.json's holdSooner block, read once; {} when the file can't be read (then it is off).
static func holdSooner() -> Dictionary:
	if _hold == null:
		var j = JSON.parse_string(FileAccess.get_file_as_string(HOLD_PATH)) if FileAccess.file_exists(HOLD_PATH) else null
		_hold = j.holdSooner if j is Dictionary and j.get("holdSooner") is Dictionary else {}
	return _hold


const LIGHT_FPS: int = 30   # Performance's Light setup caps the frame at this (Engine.max_fps 30): a frame runs two ticks and a rollback lands in it
static var lightForce: int = -1   # tests only: 1 a Light copy, 0 not; -1 the engine's frame cap says


## Whether this PC is a Light copy for the hello's delay (docs/net/light-delay.md): its frames are capped at LIGHT_FPS or under.
static func lightCopy() -> bool:
	if lightForce >= 0:
		return lightForce == 1
	return Engine.max_fps > 0 and Engine.max_fps <= LIGHT_FPS


## The hello's delay options for this PC (NetDelay.choose's opts): --lan-delay's floor, a test's (on a LAN the chooser always says 2, as
## nothing is predicted there; the larger proposal wins, so one PC asking is enough), and a Light copy's rule: NetDelay.LIGHT_DELAY on a
## link of NetDelay.LIGHT_RTT_MS and up, and no more on its own account.
static func helloOpts(args_: Dictionary) -> Dictionary:
	var o: Dictionary = {}
	if args_.has("lan-delay"):
		o["minDelay"] = int(args_["lan-delay"])
	if lightCopy():
		o["light"] = true
	return o


const CARD_DROP_MS: float = REMATCH_GIVE_UP_MS   # nothing from the other PC this long at the match-over card: it's gone. As long as a rematch is already waited for: the second to press Play again says it once and builds the next match, silent all that while
const CARD_QUIET_MS: float = 20000.0   # this long silent with Play again pressed: the card says it is still waiting
var cardDropMs: float = CARD_DROP_MS   # the check's control shortens it
var cardDrop: bool = false             # UI's switch (features.json lan_card_drop)
var _cardGone: bool = false            # the other PC was dropped at the card: it's told goodbye each frame, so that one that comes back isn't left offering Play again


## A frame while the game is paused (SimHost.advance, as the kit patches it): the link and the packets go on, no tick runs, and the other PC is told.
## Before this PC's match has run a tick, the game is held by its card (the waiting card, the warning, the match-over card: UI's start menu and pause
## menu hold the sim, as main.gd's _hold_for_overlay does), not paused in a match: the link and the hello go on and nothing is said, so the friend's
## PC still starts (with the pause said there, each PC waited on the other's "paused" and neither card ever closed).
func idle() -> void:
	if net == null or _adoptPending or _rematchPending:
		return
	var now: float = clock.call() if clock.is_valid() else float(Time.get_ticks_usec()) / 1000.0
	_gate()
	_keepCalling(now)
	if begun() or not quietBefore:
		net.idle(now)
	else:
		net.frame(now, 0)   # the handshake, and the session's packets once it starts; frame 0 runs no tick
	# The match-over card holds the game, so no tick runs the drop rule: ENet alone would take 3 to 5 minutes (PEER_TIMEOUT), with Play again waiting all that
	# time. Judged here, after this frame's packets are in, so this PC's own long frame is never read as the friend's silence.
	if cardDrop and net.session != null and SimCore.ended(gameHost.S) and net.heardAt >= 0.0 and now - net.heardAt > cardDropMs:
		_checkDrop(now)
		_cardGone = droppedAt >= 0
		wantAgain = false   # a press from before the drop starts nothing: the other PC has been told goodbye
	if _cardGone:
		net.tr.send(now, {"hs": "bye"})
	if peer != null:
		peer.frame(now, FOREVER)
	if two and entered and followInIdle:
		_follow(gameHost.S)   # a pause runs a rollback the other PC's late inputs call for, and the re-run's step leaves fight 0 in S
	_lastTickAt = -1.0   # a pause isn't a slow frame
	if not _pauseSaved and begun():   # (a match that hasn't run a tick has nothing to keep)
		_pauseFrames += 1
		if _pauseFrames >= PAUSE_CARD_FRAMES:
			_pauseSaved = true
			save("pause")   # once on entering each pause, when its card is up: Orb pauses to write a note
	_report(now)


## The end of a frame (the kit's SimHost.advance): S holds this PC's fight for the picture, whatever ran since the last tick.
func view() -> void:
	if two and entered and net != null and gameHost.S != null and gameHost.S.stage != null:
		_follow(gameHost.S)


## The caller, before the other PC has answered: call again every few seconds.
func _keepCalling(now: float) -> void:
	if _addr == "" or local != 1 or net.session != null or lost or not (net.tr is NetEnetTransport):
		return
	var t: NetEnetTransport = net.tr
	if t.connected():
		return
	if _dialAt < 0.0:
		_dialAt = now
	elif now - _dialAt >= REDIAL_MS:
		_dialAt = now
		redials += 1
		t.redial(_addr, PORT)


## A press now lands `delay` ticks on, and a frozen tick reads no input. So while the freeze lasts past that, keep it back (the hub holds a press, as it does through a hit-stop offline).
static func _frozenPast(S: SimState, delay: int) -> bool:
	var left: int = maxi(int(ceil(S.dirS.stop / SimConst.DT)), int(S.pause.left))
	return left > delay


## The held controls of an intent, with no single-tick presses: what goes out while a press is kept back.
static func _heldOnly(i: SimIntent) -> SimIntent:
	var o: SimIntent = SimIntent.new()
	SimIntent.applyIntent(o, i)
	for k in ["guardPress", "dodge", "powerPress", "powerTap", "light", "heavy", "sig", "context", "transform", "rsStart", "rsRelease", "rsCancel", "brace"]:
		o.set(k, false)
	o.upgrade = 0
	o.special = 0
	o.taunt = 0
	o.braceDir = 0
	o.rsLag = 0
	o.stance = -1.0
	return o


func _open() -> void:
	var S: SimState = gameHost.S
	var key: String = NetHandshake.keyOf(seed, ai(), gameHost.setup_used)
	var tr: NetTransport
	if args.has("lan-loop"):
		var prof: Dictionary = NetLoopback.PROFILES[String(args.get("lan-loop"))] if NetLoopback.PROFILES.has(String(args.get("lan-loop"))) else NetLoopback.PROFILES["lan"]
		var ab := NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 11)
		var ba := NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 13)
		tr = NetLinkTransport.new(ab, ba, true)
		peerS = SimCore.createSim()
		SimCore.newMatch(peerS, seed, ai(), gameHost.setup_used)
		peer = NetHost.new(NetLinkTransport.new(ba, ab, true), peerS, 1 - local, key, NetDelay.device(1.0), NetBot.new(seed, 1 - local))
		peer.configure = func(sess: NetSession) -> void:
			tune(sess, peer)
			if two:
				sess.slotOf = SLOTS2
			if args.has("lan-ai"):
				peer.bot = NetAiDriver.new(1 - local, seed, sess)   # ... and so is the far game's, whose presses arrive late
	else:
		var host: bool = args.has("lan-host")
		var addr: String = String(args.get("lan-host" if host else "lan-join", ""))
		_addr = addr
		if online != null:   # online: the link the code swap opened (NetWebRtcTransport, or a check's stand-in)
			tr = online.transport()
			if tr == null:
				failed = "the online link closed before the match began"
				return
		elif openFn.is_valid():   # a check's in-memory link in place of the port
			tr = openFn.call(host, addr)
			if tr == null:
				failed = "the port's in use"
				return
		else:
			var t: NetEnetTransport = NetEnetTransport.listen(addr, PORT) if host else NetEnetTransport.dial(addr, PORT)
			if t.failed != "":
				failed = "this PC's address has changed, or the port's in use"   # the address stays out of the log (Legal RL-230)
				return
			if host:
				t.allowPrefix = prefixOf(addr)
			tr = t
	net = NetHost.new(tr, S, local, key, NetDelay.device(1.0), pad)
	var stamp: String = String(_buildInfo().get("commit", ""))
	net.hs.commit = stamp if stamp.length() >= 7 and stamp.is_valid_hex_number() else ""   # ("unknown" or none: not compared)
	shareMatch(not args.has("lan-join"))
	holdForWarning()
	net.hs.opts = helloOpts(args)   # --lan-delay's floor, and a Light copy's rule
	net.configure = setUp


## PROTO 10: a host offers its match in its hello (NetOffer); a joiner with adoptOffers builds its own from the host's. A joiner
## without it ignores the offer, and the match keys must agree as before (the kit's two PCs both play SEED and NetLan's setup).
func shareMatch(host: bool) -> void:
	if auraFn.is_valid():
		net.hs.aura = auraFn.call()   # this player's look for the friend's screen: never compared, never hashed
	if host:
		net.hs.offer = NetOffer.of(seed, ai(), gameHost.setup_used)
	elif adoptOffers:
		net.hs.adopt = adoptMatch
	if host or not adoptOffers:
		_saySettings()   # a joiner that adopts says its own once the host's match is built: its seat is picked then


func _saySettings() -> void:
	net.hs.assists = cleanAssists(assistsFn.call(hubSlot)) if assistsFn.is_valid() else null
	net.hs.push = cleanPush(pushFn.call(hubSlot)) if pushFn.is_valid() else null


static func cleanPush(v):
	return v if v is String and (v == "face" or v == "stick") else null


## The names as a setup holds them, once each and in SimAct's order; null for anything else (another PC's word is never taken as it comes).
static func cleanAssists(v):
	if not (v is Array) or (v as Array).size() > SimAct.ASSISTS.size():
		return null
	var out: Array = []
	for name in SimAct.ASSISTS:
		if (v as Array).has(name):
			out.append(name)
	return out if out.size() == (v as Array).size() else null


## What each player's own PC says of them, set on both PCs from the two hellos. The match's setup held the HOST PC's idea of both seats, so a
## joiner's Simple layout lost its auto burst and auto special, and a joiner who pushes with the buttons was left on the stick. Each of the two
## changes nothing when either hello said none. 2v2's pushes are left as they were: its two fights share one list by place.
func _setSettings() -> void:
	var mine = cleanAssists(net.hs.assists)
	var theirs = cleanAssists(net.hs.theirAssists)
	var myWay = cleanPush(net.hs.push)
	var theirWay = cleanPush(net.hs.theirPush)
	var helps: bool = mine != null and theirs != null
	var pushes: bool = myWay != null and theirWay != null and not two
	if not helps and not pushes:
		return
	var S: SimState = gameHost.S
	var su: Dictionary = (gameHost.setup_used as Dictionary).duplicate(true)
	var mySlot: int = localSlot()
	var theirSlot: int = int(SLOTS2[1 - local]) if two else 1 - local
	if helps:
		var all: Array = su.get("assists", [])
		for side in [[mySlot, mine], [theirSlot, theirs]]:
			var slot: int = side[0]
			while all.size() <= slot:
				all.append([])
			all[slot] = side[1]
			var bits: int = 0
			for name in side[1]:
				bits |= 1 << SimAct.ASSISTS.find(name)
			var f = S.fighters[slot] if S.stage == null else bodyAt(S, slot)
			f.act.assist = bits
		su["assists"] = all
	if pushes:
		var ways: Array = ["stick", "stick"]
		ways[mySlot] = myWay
		ways[theirSlot] = theirWay
		if ways.has("face"):
			su["pushMode"] = ways
		else:
			su.erase("pushMode")   # both on the stick: the setup names none, as on one PC
		DirBeam.pushModes = DirBeam.pushModesOf(su)
	gameHost.setup_used = su


## The friend's aura, as their hello carried it and made safe (UI's UiAura.clean: an unknown pattern is the fighter's own, an unknown colour the
## pattern's own), or null when their hello carried none (an older copy) or there is no link yet. A look for the screen (SimHost.peer_aura):
## never the sim, never a hash. Cleaned on every read, so nothing raw is ever handed on.
func peerAura():
	if net == null or net.hs.theirAura == null:
		return null
	return auraCleanFn.call(net.hs.theirAura) if auraCleanFn.is_valid() else {}


## The match's slot this PC's player plays (SimHost.local_slot): the host the first, a joining PC the second; with two fights, its pair's.
func localSlot() -> int:
	return int(SLOTS2[local]) if two else local


## The host's match, built on this PC: its seed, AI flags and setup exactly, then the match key and the world the hello compares.
func adoptMatch(o: Dictionary) -> String:
	var built: bool = int(o.seed) == seed and (o.ai as Dictionary) == ai() and (o.setup as Dictionary) == gameHost.setup_used   # a rematch's offer: this PC built that match already
	if not adoptKeeps and not built:
		seed = int(o.seed)
		matchAi = (o.ai as Dictionary).duplicate(true)
		var su: Dictionary = (o.setup as Dictionary).duplicate(true)
		if adoptFn.is_valid():
			adoptFn.call(seed, matchAi, su)
			if buildingFn.is_valid() and bool(buildingFn.call()):   # the game builds it over frames: the hello waits for it (_adoptDone)
				_adoptPending = true
				net.hs.adoptPending = true
				return ""
		else:
			SimCore.newMatch(gameHost.S, seed, matchAi, su)
			gameHost.setup_used = su
	net.hs.matchKey = NetHandshake.keyOf(seed, ai(), gameHost.setup_used)
	net.hs.world = NetWorld.digest(gameHost.S)
	_saySettings()
	return ""


## The match the game was building is built: an adopted one's key and world for the hello, or a rematch's link. Each frame while one is.
func _adoptDone() -> void:
	if not (_adoptPending or _rematchPending) or (buildingFn.is_valid() and bool(buildingFn.call())):
		return
	if _adoptPending:
		_adoptPending = false
		if net != null:
			net.hs.matchKey = NetHandshake.keyOf(seed, ai(), gameHost.setup_used)
			net.hs.world = NetWorld.digest(gameHost.S)
			_saySettings()
			net.hs.built()
	if _rematchPending:
		_rematchPending = false
		_rematchOpen()


## Whether this PC has the host's match built (a joiner that adopts), so the game's ticks may go through this from now (NetLanLink).
func adoptBuilt() -> bool:
	return net != null and net.hs.adopted and not _adoptPending


## This PC's match's AI flags: the host's once adopted, else the kit's.
func ai() -> Dictionary:
	return matchAi if not matchAi.is_empty() else aiFor(args)


## The /24 of an address, as a prefix: "192.168.1." for 192.168.1.20.
static func prefixOf(addr: String) -> String:
	return addr.left(addr.rfind(".") + 1)


## The window's title, and a line in the log every ten seconds and every 600 ticks.
func _report(now: float) -> void:
	var sess: NetSession = net.session
	if net.hs.failed != "":
		_say("Couldn't start: " + net.hs.failed)
	elif sess == null and lost:
		_say("Couldn't start: the link to the other PC was lost")
	elif sess == null:
		_say("Waiting for the other PC")
	elif not sess.desync.is_empty():
		_say("OUT OF STEP at tick %d.%s Close both and tell the EP" % [int(sess.desync.get("tick", -1)), " A report was saved." if desyncReport != "" else ""])
	elif not net.tr.isOpen() and droppedAt < 0:
		_say("The other PC has gone")
	elif net.paused:
		_say("Paused. The other PC waits for you")
	elif net.remotePaused and droppedAt < 0:
		_say("Paused by the other player")
	elif SimCore.ended(gameHost.S):
		_say("The match is over. Close both windows")
		if not _savedOver and overSure():   # (an end still a guess would use up the one save)
			_overFrames += 1
			if not cardsTold or _overFrames >= OVER_CARD_FRAMES:   # with a HUD the file waits for the match-over card (cardUp)
				_saveOverNow()
	elif two and bodyAt(gameHost.S, NetSession.slotNow(gameHost.S, SLOTS2[local])).out:
		_say("You're out. Your partner fights on")
	elif droppedAt >= 0:
		_say(goneWords(gameHost.S.hordeOn, _goneDown))
	else:
		_say("Connected, input wait %d ticks" % sess.delay)
	if now - _logAt >= 10000.0 or (sess != null and sess.frame % 600 == 0 and sess.frame != _logTick):
		_logAt = now
		_logTick = sess.frame if sess != null else -1
		_log(now)
	_discover(now)
	_afterMatch(now)
	_giveUp(now)
	_emitState(now)


func _say(s: String) -> void:
	if s == _state:
		return
	_state = s
	_log(0.0)
	if sayTitle and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_title("Orb Combat EX, LAN test: " + s)


func _log(_now: float) -> void:
	if not args.has("lan-log"):
		return
	var sess: NetSession = net.session if net != null else null
	var line: String = "%s; %s" % [Time.get_datetime_string_from_system(), _state]
	if net != null and net.hs.offerWhy != "":   # the host's match refused: which part, game words only
		line += "; the host's match refused: %s" % net.hs.offerWhy
	if net != null and net.hs.worldDiff != "":   # the title says it plainly; the log says which part, and both PCs' worlds
		line += "; the worlds differ: %s; this PC's %s, the other's %s" % [net.hs.worldDiff, NetWorld.line(net.hs.world), NetWorld.line(net.hs.theirWorld)]
	if sess != null:
		line += "; tick %d, delay %d, rollbacks %d, deepest %d, checks matched %d, ping %.1f ms, packets in %d out %d, guess limit %d" % [sess.frame, sess.delay, sess.rollbacks, sess.maxDepth, sess.checksMatched, net.rttMs(), net.tr.pktIn, net.tr.pktOut, sess.maxAhead]
		line += "; frames: worst %.0f ms, over 50 ms %d, over 100 ms %d, ticks dropped %d, most re-run in a frame %d, waits %d, stalls %d" % [float(_fr.get("worst", 0.0)), int(_fr.get("slow50", 0)), int(_fr.get("slow100", 0)), int(round(float(_fr.get("dropped", 0.0)))), int(_fr.get("most", 0)), net.waits - int(_fr.get("waits0", 0)), sess.stalls - int(_fr.get("stalls0", 0))]
		if two:
			line += "; view fight %d (%s), view changes %d, moved between ticks %d" % [viewFight, "his partner's" if viewFight >= 0 and viewFight != NetSession.slotNow(gameHost.S, SLOTS2[local]) / 2 else "his own", viewChanges, viewMoves]
		_fr = {"waits0": net.waits, "stalls0": sess.stalls}
	var path: String = String(args["lan-log"])
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line(line)
		f.close()


## A tick's time since the last: within a frame the ticks follow at once, so the longest gap in a log line is about its worst frame. Past 100 ms the game loop drops the rest.
func _frame(now: float) -> void:
	if _lastTickAt >= 0.0:
		var gap: float = now - _lastTickAt
		_fr["worst"] = maxf(float(_fr.get("worst", 0.0)), gap)
		if gap > float(SLOW_MS[0]):
			_fr["slow50"] = int(_fr.get("slow50", 0)) + 1
			if slowFrames.size() < SLOW_KEEP:
				slowFrames.append([net.session.frame if net != null and net.session != null else -1, int(round(gap))])
		if gap > float(SLOW_MS[1]):
			_fr["slow100"] = int(_fr.get("slow100", 0)) + 1
			_fr["dropped"] = float(_fr.get("dropped", 0.0)) + (gap - float(SLOW_MS[1])) / (1000.0 / 60.0)
	_lastTickAt = now


## A line in the log now, with the tick: a change of the view, or S found holding another fight.
func _note(msg: String) -> void:
	if not args.has("lan-log"):
		return
	var path: String = String(args["lan-log"])
	var f := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_line("%s; %s; tick %d" % [Time.get_datetime_string_from_system(), msg, net.session.frame if net != null and net.session != null else -1])
		f.close()


var _controlsSeen: String = ""   # logControls' last line


## The LAN log's line on this PC's controls, written at the match's start and again whenever it changes: how many pads Godot lists, and what each of the hub's two
## seats is on. A pad is named by its place in that list (1 is the first listed), never by its name: these logs come to us from friends.
func logControls() -> void:
	var hub = gameHost.get("hub")
	if hub == null or not args.has("lan-log"):
		return
	var pads: Array = Input.get_connected_joypads()
	var seats: Array = []
	for s in range(2):
		var what: String = "nothing"
		if bool(hub.claimed[s]):
			what = String(hub.slot_device[s])
			if what == "pad":
				var at: int = pads.find(int(hub.slot_pad[s]))
				what = "pad %d" % (at + 1) if at >= 0 else "a pad no longer listed"
		seats.append(what)
	var line: String = "controls: %d pad(s) listed; this PC's seat %d is on %s; the other seat on %s" % [pads.size(), hubSlot + 1, seats[hubSlot], seats[1 - hubSlot]]
	if line != _controlsSeen:
		_controlsSeen = line
		_note(line)


## What happens to a gone PC's fighter, for the title and the log: in a Pile-On its seat empties (sim/director/horde.gd _seats), else the computer plays it.
func _whoPlays() -> String:
	return "you play on alone" if gameHost.S.hordeOn else "the computer plays its fighter"


## Nobody up once the other seat is emptied: DirHorde ends the run then, so no words may say the player plays on.
static func leftDown(S: SimState, me: int) -> bool:
	return S.hordeOn and S.horde.over == 0 and (S.fighters[me].out or S.fighters[me].hd.phase == 7)


## The "gone" state; "down" also before the drop is taken (a closed link is seen first).
static func goneState(dropped: bool, wasDown: bool, S: SimState, me: int) -> Dictionary:
	return {"state": "gone", "down": wasDown or (not dropped and leftDown(S, me))}


static func goneWords(pile: bool, down: bool) -> String:
	if down:
		return "The connection dropped while you were down. The run is over."
	return "The other PC has gone: %s" % ("you play on alone" if pile else "the computer plays its fighter")


static func goneBanner(n: int, pile: bool, down: bool) -> String:
	if n % 2 == 0 or down:
		return "THE OTHER PC HAS GONE"
	return "YOU PLAY ON ALONE" if pile else "THE COMPUTER PLAYS ITS FIGHTER"


## The other PC is gone (its link closed, or nothing from it for dropAfter): the computer takes its seat from frame + delay (a Pile-On's director then
## empties it), and this PC rolls nothing back (NetSession.dropSlot). Only once; a PC that comes back after it finds the match parted (OUT OF STEP).
func _checkDrop(now: float) -> void:
	if not handOver or droppedAt >= 0 or net.session == null:
		return
	if net.tr.isOpen() and not (net.heardAt >= 0.0 and now - net.heardAt > dropAfter) and not net.hs.bye:   # a friend who left mid-match is gone at once
		return
	_goneDown = leftDown(gameHost.S, 1 - net.remote)
	droppedAt = net.session.dropSlot(net.remote)
	_droppedMs = now
	_note("the other PC has gone: %s from tick %d" % [_whoPlays(), droppedAt])


var endQuiet: bool = false   # UI's switch (features.json lan_gone_after_end): once the match is over the banner only says they've gone


## The game's own notice of it, not only the window's title: a banner (the HUD shows the sim's banners), now and again for a while.
## It goes in the tick's output, which the game drains and clears; nothing of the sim's state is touched.
func _notice(now: float, S: SimState) -> void:
	if droppedAt < 0 or now - _droppedMs > NOTICE_FOR or (_noticeMs >= 0.0 and now - _noticeMs < NOTICE_EVERY):
		return
	_noticeMs = now
	SimFx.banner(S, goneBanner(notices, S.hordeOn, _goneDown or (endQuiet and SimCore.ended(S))), "#ffd060", 2.2)
	notices += 1


## NetSession.onDesync. A method on purpose: a lambda that uses this link holds it, and the link holds the session (through net), so neither was
## ever freed. Give what this link owns a method, never a lambda.
func _sessionDesync(_s: NetSession) -> void:
	_onOutOfStep()


## A report from this PC (the one press, or UI's panel): a mark at the present tick with a tag and a note, and a save with the replay
## up to the confirmed tick. Returns the file's name ("" before the match has started).
## The two PCs stopped agreeing (NetSession.onDesync, once): a report is saved by itself, marked "desync" with the tick, as the folder's
## README says (Legal RL-342). The title says "A report was saved." only if it was.
func _onOutOfStep() -> void:
	if desyncSaves and net != null and net.session != null:
		desyncReport = report("desync", "out of step at tick %d" % int(net.session.desync.get("tick", -1)))


## UI's net_state now (docs/ui/lan-cards.md section 8), for the states that exist so far (the plan's steps 1 to 3). The code, the
## games list and the rematch states come with steps 4 and 5. UI draws the words; this says only which state.
func netState(now: float) -> Dictionary:
	if _cancelled or _rematchPending:
		return {"state": "off"}
	if net == null:
		if online != null:
			return _onlineState()
		if failed != "":
			return {"state": "failed", "reason": "port" if local == 0 else "no_answer"}
		if disc != null and disc.finding:
			return {"state": "join_looking", "games": disc.list(now)}
		if joinCode != "":
			return {"state": "join_calling", "code": joinCode}
		if disc != null and disc.hosting:
			var hw: Dictionary = {"state": "host_waiting", "code": disc.code()}
			var own: int = _pct(_buildProgress()) if buildingFn.is_valid() and bool(buildingFn.call()) else -1
			if own >= 0:
				hw["progress"] = own   # this PC's own match, still being built behind the waiting card
			return hw
		return {"state": "off"}
	if _noAnswer:
		return {"state": "failed", "reason": "no_answer"}
	var hs: NetHandshake = net.hs
	if hs.failed != "":
		return {"state": "failed", "reason": hs.failReason}
	var sess: NetSession = net.session
	if sess == null and lost:
		return {"state": "failed", "reason": "lost"}   # never "getting ready" on a link that has gone (Orb's LAN test of d0e047ef)
	if sess == null:
		if local == 0:
			if hs.heardAt >= 0.0:
				if hs.theirBuilding >= 0.0 and hs.theirBuilding < 1.0 and (now < 0.0 or now - hs.theirBuildingAt < 6.0 * NetHandshake.BUILD_EVERY_MS):   # held 6 s: a joiner's frame can last seconds (a planet's load step)
					return {"state": "host_ready", "building": _pct(hs.theirBuilding)}   # the friend's PC is still building this match
				return {"state": "host_ready"}
			if online != null:
				return {"state": "online_connecting"}   # connected; the friend's hello is on its way
			return {"state": "host_waiting", "code": disc.code()} if disc != null else {"state": "host_waiting"}
		if _adoptPending:
			var p: int = _pct(_buildProgress())
			return {"state": "join_building", "progress": p} if p >= 0 else {"state": "join_building"}
		if online != null and (hs.heardAt < 0.0 or (adoptOffers and not hs.adopted)):
			# The host says it is still building: the card says the world is being built, with no percent (it would be the host's, and this PC's own build follows).
			return {"state": "join_building"} if net.waitAt >= 0.0 else {"state": "online_connecting"}
		if hs.heardAt < 0.0 or (adoptOffers and not hs.adopted):   # a PC that adopts has no match to warn about before the host's offer
			return {"state": "join_calling", "code": joinCode} if joinCode != "" else {"state": "join_calling"}
		if hs.hold:
			return {"state": "join_warning", "match": _matchInfo()}
		return {"state": "join_ready"}
	if not sess.desync.is_empty():
		return {"state": "out_of_step", "saved": desyncReport != ""}
	if hs.bye and (SimCore.ended(gameHost.S) or byeIsLeft):
		return {"state": "friend_left"}   # they went back to the menu from the result card, which says so
	if droppedAt >= 0 or not net.tr.isOpen() or hs.bye:
		return goneState(droppedAt >= 0, _goneDown, gameHost.S, 1 - net.remote)   # silent, closed, or quit mid-match: the match's line says so (docs/ui/lan-cards.md section 5)
	if SimCore.ended(gameHost.S):   # the match-over card: who has pressed Play again, and, once either card has set something, the friend's fighter and the host's ground
		var over: Dictionary = {"state": "over_waiting" if wantAgain else ("friend_wants_rematch" if hs.theirAgain >= rematches else "off")}
		if not two and (_carded or nextPick != "" or nextGround != "" or _theirs("pick") != "" or _theirs("ground") != ""):
			over["friend"] = friendFighter()
			over["ground"] = ground()
		if cardDrop and wantAgain and net.heardAt >= 0.0 and now - net.heardAt > CARD_QUIET_MS:
			over["quiet"] = true
		return over
	if net.remotePaused and (begun() or not quietBefore):   # a pause said before this PC's match began is about a card, or the last match
		return {"state": "paused_by_friend"}
	if now >= 0.0 and net.heardAt >= 0.0 and now - net.heardAt > SILENT_MS:
		return {"state": "silent"}
	return {"state": "off"}


## The link to the friend closed before the match began, or they said bye (their game dropped its build), after the friend was heard: ENet dropped a PC that went quiet too long (before the
## longer limits, a big planet's last frame on the old PC), or the friend's game closed. Before this, both cards said "getting ready" for ever,
## and the joiner's calls again were turned away by a host still holding the dead link. Now it is a card on each PC, said once in the log.
func _checkLost() -> void:
	if lost or net == null or net.session != null or net.hs.heardAt < 0.0 or (net.tr.isOpen() and not net.hs.bye) or _cancelled:
		return
	lost = true
	net.hs.failed = LOST   # the handshake stops here too: no hello and no match, even if a packet still came through
	net.hs.failReason = "lost"
	_note("the link to the other PC was lost before the match began")


## A change of state goes to UI (onNetState) and, by name only, to the LAN log. Two are passing events: "starting" when the match
## begins (its first tick runs in the frame its session starts) and "back" when packets return after "silent". A rematch owes its
## "starting" (_startOwed): with the wait kept it can start straight from "online_connecting", or from "off" on a tick.
func _emitState(now: float) -> void:
	_checkLost()
	if statesOff:
		return
	var s: Dictionary = netState(now)
	var was: String = String(_ns.get("state", ""))
	if String(s.state) == "off" and (PRE_MATCH.has(was) or (_startOwed and net != null and net.session != null)) and not _cancelled:   # after cancel() or leave(), "off" is off
		s = {"state": "starting"}
	elif String(s.state) == "off" and was == "silent" and not _cancelled:
		s = {"state": "back"}
	if String(s.state) == "starting":
		_startOwed = false
		if swapped:
			s["swapped"] = true   # both wanted one fighter: each screen says they've swapped
	if s == _ns:
		return
	_ns = s
	var kept: Dictionary = s.duplicate(true)
	if String(s.state).begins_with("online_"):
		kept.erase("code")   # an online code is an address (Legal B3): on screen only, never kept
	stateLog.append(kept)
	if String(s.state) != was:   # (a build's progress changes the state's numbers, not its name: the log says the name once)
		_note("net_state %s%s%s" % [s.state, (" " + String(s.reason)) if s.has("reason") else "", " saved" if bool(s.get("saved", false)) else ""])
	if onNetState.is_valid():
		onNetState.call(s)


## What the warning card shows on the joining PC: the host's planet size, who plays whom (fighter ids; UI names them) and, when the host set
## one, its wave count ("waves") and attack speed ("pace"), and the kind of ground it picked ("start").
func _matchInfo() -> Dictionary:
	var S: SimState = gameHost.S
	var me: int = int(SLOTS2[local]) if two else local
	var other: int = int(SLOTS2[1 - local]) if two else 1 - local
	var a = bodyAt(S, me) if two else S.fighters[me]
	var b = bodyAt(S, other) if two else S.fighters[other]
	var info: Dictionary = {"mode": modeOf(gameHost.setup_used), "planet_size": WorldPlanetSize.nameOf(gameHost.setup_used), "you": String(a.id) if a != null else "", "friend": String(b.id) if b != null else ""}   # "mode": "duel" or "pile_on", which match the joiner is accepting
	if gameHost.setup_used.has("waves"):
		info["waves"] = int(gameHost.setup_used.waves)   # the host's wave count (rulings-2026-12-20 section 4): the joining player sees it before the match
	if gameHost.setup_used.has("pace"):
		info["pace"] = String(gameHost.setup_used.pace)   # ... and its attack speed (docs/combat/game-speed.md)
	if gameHost.setup_used.has("aiLevel"):
		info["level"] = str(gameHost.setup_used.aiLevel)   # ... and the computer's level, for the joiner's card (UI)
	if gameHost.setup_used.has("startKind"):
		info["start"] = String(gameHost.setup_used.startKind)   # ... and the kind of ground the host picked (docs/ui/pick-your-ground.md section 3)
	return info


## The joining PC holds its hello until its player has read the warning (needWarning; UI's J3).
## Step 4, UI's Host: this PC hosts on its home-network address (me), and answers the joiners' "who" while it waits for one friend.
## The game link opens as soon as the match is built (_listen, from poll), whether or not the game ticks. link: the game's NetDiscoveryUdp; a Bus in the checks.
func host(me: String, link: NetDiscovery.Link) -> void:
	local = 0
	hubSlot = 0
	args["lan-host"] = me
	disc = NetDiscovery.new(link, me)
	disc.hosting = true


## Tools' two-sided capture (docs/net/plans/online-webrtc.md section 4; docs/tools/friend-copy-plan.md section 3, row 12): this game's match over
## a simulated network to a second game in this program, so a capture draws what a player's screen shows when the friend's presses arrive
## late and the game rolls back. Call it once the match is built; it sets gameHost.lan, and the far game builds the same match (seed, setup).
##   side      0 draws the host's screen, 1 the joiner's
##   profile   a NetLoopback profile: its ping, jitter and loss (p80j and p200 for the friend's copy)
## Both fighters are the game's own AI sent as presses (NetAiDriver), so the far side's arrive late as a player's would: with the AI inside
## the sim on both, every input is known and nothing ever rolls back. So the match must have v2 slots (the driver needs them) and its AI flags
## off, and the scene must write nothing into the sim after it starts (the far game wouldn't have it, and the two would part). The link's
## clock counts the game's ticks, so a capture, which steps far slower than play, meets the profile's delays in ticks as a player would.
## Nothing is saved, no checkpoint hash is kept (none runs on a worker thread, which a web build may not have), and no socket is opened.
## null, with captureWhy saying why, for a side, a profile or a match it can't use.
static func capture(gameHost, side: int, profile: String, seed_: int) -> NetLan:
	captureWhy = _captureWhy(gameHost, side, profile)
	if captureWhy != "":
		return null
	var l := NetLan.new(gameHost, {"lan-loop": profile, "lan-as": str(side), "lan-ai": true})
	l.seed = seed_
	l.saveOff = true
	l.sayTitle = false
	l.reportBanner = false
	l.clock = func() -> float: return float(gameHost.ticks) * 1000.0 / 60.0
	gameHost.lan = l
	return l


static func _captureWhy(gameHost, side: int, profile: String) -> String:
	if side != 0 and side != 1:
		return "side %d: 0 draws the host's screen, 1 the joiner's" % side
	if not NetLoopback.PROFILES.has(profile):
		return "no network profile '%s' (%s)" % [profile, ", ".join(PackedStringArray(NetLoopback.PROFILES.keys()))]
	if gameHost == null or gameHost.S == null or gameHost.S.fighters.size() != 2:
		return "no one-on-one match to play"
	if gameHost.lan != null:
		return "the match is already played over a link"
	var v2 = (gameHost.setup_used as Dictionary).get("v2")
	if not (v2 is Array) or (v2 as Array).size() < 2 or not bool(v2[0]) or not bool(v2[1]):
		return "the match has no v2 slots (setup \"v2\": [true, true]), which the AI driver needs"
	for f in gameHost.S.fighters:
		if f.ai != null:
			return "the match has the sim's own AI on a slot: its AI flags must be off (the drivers play both)"
	return ""


## Online, the host (docs/net/plans/online-webrtc.md): its offer is made now, while its match is built; the link opens once the friend's
## reply is pasted (replyOnline) and their game has connected. No discovery and no home-network address.
func hostOnline(on: NetOnline, now: float) -> void:
	local = 0
	hubSlot = 0
	args["lan-host"] = ""
	online = on
	online.start(now)


## Online, the joiner: nothing is made or sent until the host's code is pasted (joinOnline).
func findOnline(on: NetOnline) -> void:
	local = 1
	hubSlot = 0 if two else 1
	online = on


## The joiner's paste of the host's code. False if it isn't taken (pasteWhy says why).
func joinOnline(text: String, now: float) -> bool:
	if online == null or not online.takeOffer(text, now):
		return false
	args["lan-join"] = ""
	return true


## The host's paste of the friend's reply. False if it isn't taken (pasteWhy says why).
func replyOnline(text: String, now: float) -> bool:
	return online != null and online.takeReply(text, now)


## Why the last paste wasn't taken: code_bad, code_kind, version or code_old; "" when it was.
func pasteWhy() -> String:
	return online.pasteWhy if online != null else ""


## The code swap's frame, until its link is open and the game link has it.
func _swap(now: float) -> void:
	if online != null and net == null and not _cancelled:
		online.poll(now)


## The states of the code swap (UI's cards): online_making (asking for this computer's internet address), online_host_code and
## online_join_reply (this side's code, to send), online_connecting, or failed with no_webrtc, no_internet or no_route. "off" while the
## joiner's paste box waits. The code is in the state for the card only: never in the log or the state log.
func _onlineState() -> Dictionary:
	match online.state:
		"failed":
			return {"state": "failed", "reason": online.why}
		"making":
			return {"state": "online_making"}
		"code":
			return {"state": "online_host_code" if local == 0 else "online_join_reply", "code": online.code}
		"connecting", "open":
			return {"state": "online_connecting"}
	if failed != "":
		return {"state": "failed", "reason": "no_route"}
	return {"state": "off"}


## UI's Join card: look for games on the home network (join_looking, with the list).
func find(me: String, link: NetDiscovery.Link) -> void:
	local = 1
	hubSlot = 0 if two else 1
	disc = NetDiscovery.new(link, me)
	disc.finding = true


## UI's pick, or a typed code: call that game on this PC's home network. False if the code isn't one.
func join(code: String) -> bool:
	if disc == null:
		return false
	var addr: String = NetDiscovery.addrOf(code, NetDiscovery.prefixOf(disc.me))
	if addr == "":
		return false
	joinCode = code
	args["lan-join"] = addr
	disc.finding = false
	return true


## The menus' frame, before there is a match to tick: a host's link, discovery, and the state for UI.
func poll(now: float) -> void:
	_adoptDone()
	_swap(now)
	_listen()
	_sayBuilding(now)
	_discover(now)
	_afterMatch(now)
	_emitState(now)


## Online, the host, connected and still building its match: says so once a second on the open connection, before its own link to it opens, and the joiner's card says the world
## is being built. Not a handshake packet: a friend's ping sent after one would count the rest of the build as its round trip.
func _sayBuilding(now: float) -> void:
	if online == null or local != 0 or net != null or _cancelled or onlineWaitOld or not online.isOpen():
		return
	if not (buildingFn.is_valid() and bool(buildingFn.call())) or (_saidAt >= 0.0 and now - _saidAt < NetHandshake.BUILD_EVERY_MS):
		return
	var tr: NetTransport = online.transport()
	if tr != null:
		tr.send(now, {"wait": "build"})
		_saidAt = now


## A hosting PC (UI's Host) opens its game link from the menus' frame once its match is built and the game's ticks go through this
## (NetLanLink's hand-over). Its game waits behind the waiting card, which holds the sim, so no tick ran to open it (tick()): nothing listened
## on the port, and every join failed no_answer (Orb's LAN test of fdc0ed4d, 2026-12-10). Opening runs no tick; the handshake goes on in
## idle() while the card is up. A game that ticks has opened it on its first tick already, as before; a port that won't open is "failed",
## "port" on the card, as before.
func _listen() -> void:
	if not listenEarly or net != null or failed != "" or _cancelled or local != 0 or (disc == null and online == null) or not args.has("lan-host"):
		return
	if online != null and not online.isOpen():
		return   # online: the link opens when the friend's game has connected
	if _adoptPending or _rematchPending or gameHost == null or gameHost.get("lan") != self:
		return
	_open()


## Whether this PC's match has run a tick (before it, a held game is at its card, not paused in a match).
func begun() -> bool:
	return net != null and net.session != null and net.session.frame > 0


## How far the game's build of a match has got, 0 to 1 (buildProgressFn), or -1 when it can't say.
func _buildProgress() -> float:
	return float(buildProgressFn.call()) if buildProgressFn.is_valid() else -1.0


## A share 0 to 1 as a percent in steps of 5 (so the cards and the state change at most 20 times a build), or -1 for one below 0.
static func _pct(x: float) -> int:
	return -1 if x < 0.0 else int(floor(clampf(x, 0.0, 1.0) * 20.0)) * 5


## A joining PC's frame while its game's ticks don't go through this yet (NetLanLink, until the host's match is built here): the call,
## the handshake up to the host's offer and the warning, and the states. No tick of the sim runs here.
func pump(now: float) -> void:
	_adoptDone()
	_swap(now)
	if net == null and failed == "" and not _cancelled and args.has("lan-join") and (online == null or online.isOpen()):
		_open()
	if net != null and net.session == null and not _cancelled and not _noAnswer:
		_gate()
		_keepCalling(now)
		net.hs.building = _buildProgress() if _adoptPending else -1.0   # said to the host once a second while this PC builds its match
		net.frame(now, FOREVER)
	_discover(now)
	_giveUp(now)
	_emitState(now)


## Legal RL-362: no match starts while this PC's Reduce flashing isn't locked on (mayPlayFn). Each frame before the link's, so a match
## (and a rematch) waits for it; the LAN log says when it holds and when it lets go.
func _gate() -> void:
	if net == null or not mayPlayFn.is_valid():
		return
	var b: bool = not rfBlind and not bool(mayPlayFn.call())
	if b != net.hs.blocked:
		net.hs.blocked = b
		_note("held: Reduce flashing is not locked on here (Legal RL-362)" if b else "Reduce flashing locked on: not held")


## Saying bye after leave(): true until it has closed.
func leaving() -> bool:
	return _byeLeft > 0


## Discovery's frame. One friend: once one is heard, the host answers no one else (Legal RL-338).
func _discover(now: float) -> void:
	if disc == null:
		return
	if disc.hosting and net != null and (net.hs.heardAt >= 0.0 or net.session != null):
		disc.hosting = false
	disc.poll(now)


## This PC's match is over and nothing can take that back (NetSession.overFinal). A guess that a late input then undoes is not: the result card can come up on
## one, when the other PC has gone quiet at the last moment. With two fights apart (--lan-2v2) the session knows fight 0's end only, so there an end it has
## none of counts at once, as it did. With no session there's nothing left that could. Public: the game asks it too (SimHost, before a K.O. lets toggled holds go).
func overSure() -> bool:
	if not SimCore.ended(gameHost.S):
		return false
	var sess: NetSession = net.session if net != null else null
	return againLoose or sess == null or sess.overAt < 0 or sess.overFinal()


## Step 5, UI's match-over card: Play again (ready). The rematch starts when both have pressed it on an end that stands (_afterMatch). ground: what set_ground takes ("" leaves it).
## This PC's fighter and ground are fixed at the press.
func play_again(ground: String = "") -> void:
	if ground != "":
		set_ground(ground)
	wantAgain = true


## The card's fighter for this PC's player ("" keeps theirs).
func set_fighter(id: String) -> void:
	if not wantAgain:
		nextPick = id
		_carded = true


## The card's ground: "new", "fresh" or "kept". Only the host's is played; the friend reads it (ground) before pressing.
func set_ground(word: String) -> void:
	if not wantAgain:
		nextGround = word if NetHandshake.GROUNDS.has(word) else ""
		_carded = true


## The host's ground as it stands, on either PC ("new" until it says otherwise).
func ground() -> String:
	var g: String = nextGround if local == 0 else _theirs("ground")
	return g if g != "" else "new"


## The other player's fighter as their card stands: the one they pressed with, else the one their card shows, else the one they have.
func friendFighter() -> String:
	var p: String = _theirs("pick")
	return p if pickable().has(p) else str(fighters()[1 - local])


## The other player has pressed Play again on this end.
func friendReady() -> bool:
	return net != null and net.hs.theirAgain >= rematches


func _theirs(what: String) -> String:
	if net == null:
		return ""
	if net.hs.theirAgain >= rematches:   # pressed: their final word, whatever a late card says
		return net.hs.theirPick if what == "pick" else net.hs.theirGround
	return String(net.hs.theirCard[what]) if int(net.hs.theirCard.get("n", -1)) == rematches else ""


## What this PC's "again" and next hellos say of its choice: nothing at all where the card set nothing, so those packets are as they were.
func _choice() -> Dictionary:
	var c := {}
	if nextPick != "":
		c["pick"] = nextPick
	if nextGround != "":
		c["ground"] = nextGround
	return c


## The fighters of the match as it stands, [the host's, the friend's], for UI's card.
func fighters() -> Array:
	return slotsOf(gameHost.setup_used).slice(0, 2)


## A setup's fighters, as SimCore.newMatch reads them: one that names none plays the roster's first two.
static func slotsOf(su: Dictionary) -> Array:
	var s = su.get("slots")
	return (s as Array).duplicate() if s is Array and (s as Array).size() >= 2 else FighterData.order().slice(0, 2)


## The fighters a player can take: the roster's, without its reference fighter (as UI's UiModes.fighters()).
static func pickable() -> Array:
	return FighterData.order().filter(func(id) -> bool: return String(FighterData.def(id).get("role", "")) != "reference")


## The next match's two fighters. now: [the host's, the friend's]; a pick is a fighter's id, and "" or one the roster hasn't got keeps the one they have (another PC's word is
## never trusted). While two players can't share a fighter, the one who changed to the other's gets it and the other takes theirs (the EP, 26 December: both screens say so).
static func pairOf(now: Array, hostPick: String, friendPick: String, roster: Array, mirror: bool) -> Dictionary:
	var h: String = hostPick if roster.has(hostPick) else str(now[0])
	var f: String = friendPick if roster.has(friendPick) else str(now[1])
	var swap: bool = h == f and not mirror and str(now[0]) != str(now[1])
	if swap:
		if h != str(now[0]):
			f = str(now[0])
		else:
			h = str(now[1])
	var out: Array = now.duplicate()
	out[0] = h
	out[1] = f
	return {"slots": out, "swapped": swap}


## The match-over card is on the screen (the HUD, two frames after it came up): its file.
func cardUp(reason: String) -> void:
	if reason == "over" and net != null and net.session != null and gameHost.S != null and SimCore.ended(gameHost.S) and overSure():
		_saveOverNow()


## The window is closing (the HUD's _exit_tree, which then waits for the write): a match-over file still waiting for its card is asked for now, so that the wait cannot lose it.
func closing() -> void:
	if cardsTold and _overFrames > 0:
		_saveOverNow()


func _saveOverNow() -> void:
	if not _savedOver:
		_savedOver = true
		save("over")


## Back to menu (and the pause card's Main menu and Quit): say bye for a moment, then close. After a match the other PC shows friend_left;
## mid-match it shows gone, and the computer takes this side there.
func leave() -> void:
	if cardsTold and _overFrames > 0:
		_saveOverNow()      # left before the card came: the file is still kept
	MatchRecorder.flush()   # leaving a match waits for its files
	if net != null and _byeLeft < 0:
		_byeLeft = BYE_FRAMES
	_cancelled = true
	if disc != null:
		disc.hosting = false
		disc.finding = false


## After a match, and while leaving: bye, or Play again, each frame while it matters, as the link may lose any one packet.
func _afterMatch(now: float) -> void:
	if net == null:
		return
	if _byeLeft > 0:
		net.tr.send(now, {"hs": "bye"})
		_byeLeft -= 1
		if _byeLeft == 0:
			net.close()
		return
	# The second PC to press says "again" and moves on in the same call. Were that one packet lost, the other would wait on the last match for good: an adopting joiner's new handshake says
	# nothing the host would read. So it is said on, through this PC's build, until the other is seen on this round. It also tells a joiner that has built first that the host is there.
	if rematches > 0 and sendAgain and not againOnce and not _cancelled and not _noAnswer and (_rematchPending or net.session == null) and net.hs.failed == "" and net.hs.sawRound < rematches:
		var old := {"hs": "again", "n": rematches - 1}
		old.merge(_said)
		net.tr.send(now, old)
	if wantAgain and not againLoose and net.session != null and not SimCore.ended(gameHost.S):
		# A late input took back the end this was pressed on: the press goes with it, so the next match never starts on a wish for another card. The other PC never
		# heard of it: "again" is sent only once the end is sure (below), and what is sure here is so there too.
		wantAgain = false
		_ns = {}   # UI hears the present state again: its card may still say it waits
		_note("Play again taken back: a late input undid the end it was pressed on")
	if _carded and not wantAgain and not _cancelled and net.session != null and SimCore.ended(gameHost.S):   # the card as it stands, for the friend's screen; "again" says the last word
		_cardK += 1
		net.tr.send(now, {"hs": "card", "n": rematches, "k": _cardK, "pick": nextPick, "ground": nextGround})
	if _cancelled or not wantAgain or net.session == null or not overSure() or net.hs.bye:
		return
	if sendAgain:
		var again := {"hs": "again", "n": rematches}
		again.merge(_choice())
		net.tr.send(now, again)
	if net.hs.theirAgain >= rematches or net.hs.sawRound > rematches:   # both pressed, or the other PC has started the next match already
		_rematch(now)


## The next match on the same link: a seed both PCs derive from the last and the same setup (a marked setup draws a new planet), or the last start again where the host chose that; the
## two players' fighters; a new handshake of the next round, and this PC's per-match state cleared. Both PCs make it from the same two choices, so a joiner that adopts builds once,
## and the host's offer still has the last word. The warning isn't repeated (Legal RL-343).
func _rematch(_now: float) -> void:
	var word: String = nextGround if local == 0 else net.hs.theirGround
	var same: bool = (word == "fresh" or word == "kept") and not sameBlind
	_sameStart = same
	var hostPick: String = nextPick if local == 0 else net.hs.theirPick
	var friendPick: String = net.hs.theirPick if local == 0 else nextPick
	_said = _choice()
	nextPick = ""   # the next card starts clean: a pick kept on would ask for the old swap again
	nextGround = ""
	_carded = false
	rematches += 1
	wantAgain = false
	var su: Dictionary = (gameHost.setup_used as Dictionary).duplicate(true)
	if not same:
		seed = SimRng.deriveSeed(seed, "rematch")
		su = redraw(su, seed)
	swapped = false
	if not two:
		var next: Dictionary = pairOf(slotsOf(su), hostPick, friendPick, pickable(), mirrorOk)
		if next.slots != slotsOf(su):
			su["slots"] = next.slots
		swapped = next.swapped
	if net.session != null:
		net.session.close()   # the last match's checkpoint hashes awaited and its copies let go; the link stays open
	if adoptFn.is_valid():
		adoptFn.call(seed, ai(), su)
		if buildingFn.is_valid() and bool(buildingFn.call()):   # the game builds it over frames: its link opens when it is built (_adoptDone)
			_rematchPending = true
			return
	else:
		SimCore.newMatch(gameHost.S, seed, ai(), su)
		gameHost.setup_used = su
	_rematchOpen()


## The rematch's link, once its match is built: a new handshake of the next round over the same link, and this PC's per-match state cleared.
func _rematchOpen() -> void:
	var tr: NetTransport = net.tr
	var conf: Callable = net.configure
	var mine: Dictionary = net.hs.mine   # this PC's proposal for the input wait, measured for the link's first match
	net = NetHost.new(tr, gameHost.S, local, NetHandshake.keyOf(seed, ai(), gameHost.setup_used), NetDelay.device(1.0), pad)
	net.hs.round = rematches
	net.hs.choice = _said.duplicate()
	if not rematchMeasures:
		net.hs.mine = mine.duplicate()   # the same link, so the same wait, and no ping: one sent while the other PC builds is answered only after its build, which asked for 8 ticks on a LAN
	if not rematchWaitOld:
		_openAt = -1.0   # a joiner's give-up counts from this link's opening, not from its first call: on 09f9b7992 it said "no answer" on its first frame here
	_startOwed = true
	net.configure = conf
	shareMatch(local == 0)
	droppedAt = -1
	_goneDown = false
	_cardGone = false
	_droppedMs = -1.0
	desyncReport = ""
	_savedOver = false
	_pauseSaved = false
	_pauseFrames = 0
	_overFrames = 0
	_noticeMs = -1.0
	_lastTickAt = -1.0
	marks = []
	slowFrames = []   # each match's file holds its own slow frames, not the last one's
	_note("rematch %d%s%s" % [rematches, ", the same start" if _sameStart else "", ", fighters swapped" if swapped else ""])


## For the game's frame rows (docs/perf/report-frames-spec.md: tick, rerun, held), once a frame: the match's tick, and since the last call the past ticks run
## again and the times a tick was held for the other PC. A value: nothing is made on the heap in play.
func frameCounts() -> Vector3i:
	if net == null or net.session == null:
		return Vector3i(-1, 0, 0)
	var rerun: int = net.session.resimTicks
	var held: int = net.waits + net.session.stalls
	var out := Vector3i(net.session.frame, maxi(0, rerun - _atCounts.x), maxi(0, held - _atCounts.y))   # a new match counts from nought again
	_atCounts = Vector2i(rerun, held)
	return out


func holdForWarning() -> void:
	if needWarning and local != 0 and net != null:
		net.hs.hold = true


## UI's calls (docs/ui/lan-cards.md section 8) that exist so far. host(), find(), join(), play_again() and leave() come with steps 4 and 5.
func accept_warning() -> void:
	if net != null:
		net.hs.hold = false


func cancel() -> void:
	if cardsTold and _overFrames > 0:
		_saveOverNow()
	MatchRecorder.flush()
	_cancelled = true
	if online != null and net == null:
		online.close()
	if disc != null:
		disc.hosting = false
		disc.finding = false
	if net != null:
		net.close()


func save_report() -> String:
	return report("button", "")


## A joiner that has heard nothing for joinGiveUpMs stops calling: "failed", "no_answer". On a rematch's link, and online, it waits REMATCH_GIVE_UP_MS: online the link opens when the two
## games connect, which can be before the host has built its match. The wait counts from the last the host said it was building.
func _giveUp(now: float) -> void:
	if joinGiveUpMs <= 0.0 or local == 0 or net == null or net.session != null or net.hs.heardAt >= 0.0 or _noAnswer:
		return
	var waitsLong: bool = (rematches > 0 and not rematchWaitOld) or (online != null and not onlineWaitOld)
	var limit: float = maxf(joinGiveUpMs, REMATCH_GIVE_UP_MS) if waitsLong else joinGiveUpMs
	if _openAt < 0.0:
		_openAt = now
	elif now - maxf(_openAt, net.waitAt) >= limit:
		_noAnswer = true
		net.close()


func report(tag: String = "", note: String = "") -> String:
	if net == null or net.session == null:
		return ""
	marks.append({"tick": net.session.frame, "kind": "report", "tag": tag.left(80), "note": note.left(2000), "at": Time.get_datetime_string_from_system()})
	var f: String = save("report")
	if f != "" and gameHost.S != null and reportBanner:
		SimFx.banner(gameHost.S, "REPORT SAVED", "#a0e0ff", 1.6)   # the game's own notice; UI owns the words
	return f


## The final ticks' presses as a replay lists them (NetDesync.replayOf's entries, in its order), added to as ticks become final: reading the whole match back at a save held the game's thread longer the
## longer the match (about 55 ms at minute 3). An entry is never changed once it is here: a final tick's inputs do not change.
var _pressLog: Array = []
var _pressTo: int = 0             # every tick below it is in the list
var _pressLast: Array = []        # per player: [packed, second word] as last listed
var _pressOf: int = 0             # the instance id of the session the list is of (the next match starts a new one). The id, never the session: held here, it kept a dropped link alive
                                  # for good wherever a hook on that session held the link, and the match's state with it
var _head: Dictionary = {}        # the replay's header for that session, made once: making it at each save cost about 7 ms (the data's hash)
var _headOf: int = 0              # ... and of the header

func _header() -> Dictionary:
	if net.session.get_instance_id() != _headOf:
		_headOf = net.session.get_instance_id()
		_head = SimReplay.header(seed, gameHost.setup_used, ai(), 0)
	return _head

func _listPresses(sess: NetSession, upto: int) -> void:
	if sess.get_instance_id() != _pressOf:
		_pressOf = sess.get_instance_id()
		_pressLog = []
		_pressTo = 0
		_pressLast = []
		for k in range(sess.players):
			_pressLast.append([-1, 0])
	while _pressTo < upto:
		for k in range(sess.players):
			var p: int = sess.confirmedInput(k, _pressTo)
			var w: int = int(sess.words[k].get(_pressTo, 0))
			var last: Array = _pressLast[k]
			if p != last[0] or w != last[1]:
				var entry: Array = [_pressTo, int(sess.slotOf[k]) if not sess.slotOf.is_empty() else k] + SimReplay.split(p)
				if w != 0:
					entry.append(w)
				_pressLog.append(entry)
				last[0] = p
				last[1] = w
		_pressTo += 1


## The match as a file (see the top). reason: over, pause, quit, report, test. Returns the file's name, or "".
func save(reason: String) -> String:
	if saveOff:
		return ""
	if net == null or net.session == null or gameHost.S == null:
		return ""
	var sess: NetSession = net.session
	var S: SimState = gameHost.S
	var upto: int = sess.finalTo
	_listPresses(sess, upto)   # (all but the last few ticks are listed already)
	var rp: Dictionary = _header().duplicate(true)
	rp.ticks = upto
	rp.inputs = _pressLog.duplicate()   # the list's own copy; the entries themselves never change
	rp.toggles = NetDesync.togglesOf(sess.aiFrom, rp.ai, upto, sess.slotOf)
	var cps: Array = []
	sess.hashesDone()   # the checkpoint hashes run on a worker thread (NetSession._hashLater)
	for c in sess.hashFinal:
		if int(c[0]) <= upto:
			cps.append([int(c[0]), String(c[1])])
	rp.checkpoints = cps
	# S is the state after `frame` ticks: the confirmed one when nothing is predicted. Its numbers are collected here and the worker makes the hash of them (MatchRecorder, as for a solo match's file).
	var vals: Array = []
	if upto == sess.frame:
		vals = SimStage.collect(S) if S.stage != null else SimHash.collect(S, "gameplay")
	rp.final = ""
	var su: Dictionary = gameHost.setup_used
	var doc := {
		"kind": "orb-lan-match",
		"pc": "main" if local == 0 else "old",
		"slot": int(SLOTS2[local]) if two else local,
		"mode": ("2v2-together" if su.get("cross", false) else "2v2") if two else "1v1",
		"build": _buildInfo(),
		"reason": reason,
		"savedAt": Time.get_datetime_string_from_system(),
		"tick": sess.frame,
		"marks": marks.duplicate(true),
		"frames": {"slow": slowFrames.duplicate(), "rollbacks": sess.rollbackLog.duplicate()},
		"net": {"delay": sess.delay, "ahead": sess.maxAhead, "rollbacks": sess.rollbacks, "deepest": sess.maxDepth, "checksMatched": sess.checksMatched, "rttMs": net.rttMs(), "rejected": net.rejected, "droppedAt": droppedAt},
		"replay": rp,
	}
	var perf: Dictionary = perfFn.call() if perfFn.is_valid() else {}
	if not perf.is_empty():
		doc["perf"] = perf
	var dir: String = saveDir if saveDir != "" else savedDir()
	DirAccess.make_dir_recursive_absolute(dir)
	var stamp: String = Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-")
	var commit: String = commit8(doc.build)   # the build's commit, so files from different builds never mix (the EP)
	var name: String = "lan-%s-%s-%s-%s" % [commit if commit != "" else "dev", doc.pc, stamp, reason]
	var fname: String = name + ".json"
	var n: int = 2
	while saves.has(fname) or FileAccess.file_exists(dir.path_join(fname)):   # a name given to a file still being written is taken too
		fname = "%s-%d.json" % [name, n]
		n += 1
	if not DirAccess.dir_exists_absolute(dir):
		_note("could not save %s" % fname)
		return ""
	# The text and the write are the worker's (beside the name, then renamed onto it), so the game's thread, and with it the link's timing, is not held. One that fails is told to the player (take_failures).
	MatchRecorder.queue(MatchRecorder.write_doc.bind(doc, dir, fname, vals, false))
	saves.append(fname)
	_note("saved %s: the replay to tick %d, %d checkpoints, final %s" % [fname, upto, cps.size(), "yes" if not vals.is_empty() else "no (checkpoints only)"])
	return fname


## The commit's first 8 characters for a saved file's name, from the build's stamp: its id begins with them (Tools' page id is
## "<commit8>-<key8>", and the LAN kit keeps it; the stamp's own "commit" has 7). A stamp with no id gives its commit.
static func commit8(b: Dictionary) -> String:
	var id: String = String(b.get("id", ""))
	var c: String = id.get_slice("-", 0) if id != "" else String(b.get("commit", "dev"))
	return c.left(8).validate_filename()


## The exe's stamp, res://build_info.json, the one SimReplay.buildId() reads (A-NET-05): the saved file's "build" is it, and its
## replay's "build" is its id, so a LAN save names its build once. stampFor (tests) stands in for the file.
static var stampFor: Dictionary = {}

static func _buildInfo() -> Dictionary:
	if not stampFor.is_empty():
		return stampFor.duplicate(true)
	if not FileAccess.file_exists("res://build_info.json"):
		return {}
	var j = JSON.parse_string(FileAccess.get_file_as_string("res://build_info.json"))
	return j if j is Dictionary else {}
