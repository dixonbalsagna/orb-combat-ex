extends SceneTree
## NetLan's part with no socket and no picture (docs/net/lan-v1.md): two NetLans over the loopback's links, each with a scripted player who presses and keeps pressing until told it went, as the hub does.
##   godot --headless --path . --script res://net/tools/lan_check.gd -- [--ticks=1200] [--negative-control]
## Passes only if, on lan and p120:
##   - the peers agree at the end (full SimHash and field walk), and their checkpoints matched;
##   - every press goes exactly once: each peer's stored inputs hold as many as its player pressed, within one still unsent;
##   - with a 12-tick freeze every 97 ticks, at most one press in ten lands on a frozen tick (a freeze that began after the press went can still eat it);
##   - the listener's filter lets in the home network's /24 and nothing else;
##   - a longer wait asked for on one PC alone holds on both, where the chooser by itself says 2;
##   - the fx and feed of each new tick stay for the game to draw: on lan, where nothing rolls back, both peers' games get the same number;
##   - with two fights and a player in each (--lan-2v2): the same, and each PC's S holds its own fight between ticks, and each player's presses reach the fighter in that PC's fight, and (lan, no
##     rollbacks) the other fight's record holds, after each frame, exactly the events the other PC's game drew from its own fight that tick, for the picture to draw;
##   - a trade (SimStage.trade, on both peers on every run of the tick) has the two players change fights, as partners do: each PC's S follows its player, and his presses still reach him;
##   - a pause of 60 s on the second PC (its game paused: idle() each frame): the first PC says "Paused by the other player" and waits, the paused one keeps sending, and after it the match goes on
##     with every press going once and the checkpoints matching;
##   - 2v2 together (NetLan's --lan-2v2-together, with the blows from outside on as the kit has them, the pairs started side by side): the peers agree under rollbacks, each player's presses go
##     once, and blows from outside happened;
##   - with hits across fights, KOs staged on both peers on every run of the tick: one player out doesn't end the match, his PC says so and shows his partner's fight once the camera's KO close-up has
##     played, NetLan.PARTNER_TICKS sim ticks after the tick on which his fight's KO clock first reads NetLan.PARTNER_AT, not before; with both out it's over, and both say so;
##   - the view, 2v2 together with the second PC hitching (frames with no tick, then the game loop's catch-up of up to six), and with a pause on p120 whose rollback re-runs ticks: each PC holds its
##     own player's fight before every tick, where the game draws, all the time he stands, and NetLan never finds S moved between ticks;
##   - the LAN's tuning with the second PC hitching: the first PC's deepest rollback stays within NetLan.LAN_AHEAD (and one save), and time sync never waits more than NetLan.SYNC_MAX_WAIT frames in a row;
##   - the log line has the frames and the view;
##   - a saved match (NetLan.save, with the scripted hit-stops off so the inputs are the whole match): both PCs' files play back through SimReplay.play,
##     every checkpoint and the final hash matching, the two PCs' replays the same, in 1v1 (lan, p120), 2v2 together (p120) and together with the second PC
##     gone (its seat's toggle on the sim's slot, p3's);
##   - A-NET-05, a stamped build (the kit's stamp standing in for build_info.json): both PCs' saved files name the build once (the file's "build" is the stamp,
##     the replay's "build" its id), the file name keeps the commit's first 8, and both play back on that build; a LAN save loaded from disk with another
##     build's id is refused as "build" before its first tick, with both ids, as a solo replay is, and so is a save with no stamp; the desync report's
##     re-run refuses it too;
##   - the saved match's checkpoint hashes (SimHash, which walks every column) never run in the game's frame: with the fix, none on the game's
##     thread, and both PCs' saved replays byte for byte the old path's (a hash on every run of a checkpoint tick, in the frame), in 1v1 and 2v2
##     together on p120 (rollbacks re-run checkpoint ticks);
##   - NetLan's own setups (SETUP, SETUP2, SETUP2X: the folder's 1v1, 2v2 apart and together) start both PCs with the energy model on, the dash and its slip's brake, and the page's travel of 1.5,
##     and a short match on each stays in step;
##   - CD-10 (the audit's F-10), a hostile second PC: a hello asking for an input wait of 100,000 ticks fails the handshake (no session, the title says why); one
##     packet handing slot 200 to the AI is dropped whole and the match goes on in step; a flood of far-ahead inputs is dropped and the first PC's inputs stay
##     bounded; and a gone second PC (nothing from it after frame 600): its seat goes to the computer, the match goes on, the title says so and the game gets a banner;
##     in 2v2 together it's the second player's body (p3) the computer takes.
## --negative-control: with the freeze rule off, at least three presses must land on frozen ticks; with the session clearing its output, the game must get none; with two fights, a PC that doesn't move S
## to its player's fight must be caught holding the wrong one, and with no map of players to slots the second player's fighter must never act, and with inputs left on the slot after a trade the traded player
## must stop acting, and with the session clearing its output nothing of the other fight's must stay for the picture, and a PC that keeps showing its out player's fight must be caught, and a pause that
## doesn't put the view back after its rollback must be caught showing fight 0 while the player stands; with CD-10's checks off, the huge wait must be taken, the bad
## slot must reach the session (which refuses it, with no script error) and the flood must fill it; and with the hand-over off, a gone PC must freeze the match; and a LAN setup without its "power" word
## must be caught starting with the model off; a saved match with one input changed, and one whose dropped seat's toggle names the session's index
## instead of the sim's slot, must each fail to play back; and with SimReplay's build check left out (blindBuild), the foreign LAN save must play to its
## last tick, so the refusal is the build id's alone.
## With the checkpoint hash taken from the present state instead of the checkpoint's copy, the saved replays must differ from the old path's.
## Each must be caught.
## The worlds (NetWorld, in the hello): a clean pair agrees, with all four parts sent; a pair whose second PC's ground, one far
## building's place, its building count or its match differs is refused on both PCs, with the testers' sentence and the part
## named. --negative-control: with the compare off (NetHandshake.worldBlind), the pair with another ground must start.
## Out of step: with the second PC's state broken at one tick, both PCs find it and save a report by themselves (NetLan._onOutOfStep,
## the folder README's sentence), marked "desync". --negative-control: with the save off (NetLan.desyncSaves), no report, and the check
## must say so.
## The host's match (PROTO 10): a joiner that adopts builds the host's seed and setup (another seed and touch-down than its own)
## and the match plays and agrees; hostile offers (no offer, a seed out of range, a computer player in no slot, an unknown planet
## size, a setup too big or too deep, three fights, a planet dial past the data's table, of another kind or one the game doesn't have) are refused before anything is built. --negative-control: a joiner that
## answers the offer but keeps its own match (NetLan.adoptKeeps) must be refused.
## UI's net_state (docs/ui/lan-cards.md section 8): the host waits, hears its friend and starts, and the joiner calls, is ready and
## starts; a joining PC that needs the warning holds at join_warning (the host at host_ready) until accept_warning(), then the match
## starts and agrees; a friend quiet 5 s is silent, then back, never gone; a friend gone is silent, then gone; a friend's pause is
## paused_by_friend; out of step says whether the report was saved; a failed hello names its reason for UI's card (version, files,
## world, slow) and a PC that can't open its link port or no_answer. --negative-control: with the events off (NetLan.statesOff) no
## state reaches UI; with the warning gate ignored (NetHandshake.holdIgnored) the joining PC's match starts before its player read it.
## Reduce flashing (Legal RL-362): with either PC's Reduce flashing off (a joiner whose saved setting is off, then a host), no match
## starts on either PC; once its game holds it on, the match starts and agrees. --negative-control: with the gate ignored
## (NetLan.rfBlind), the PC with it off starts.
## Finding a game by its code (NetDiscovery, step 4), on an in-memory home network: every code names its host's address and every one
## letter typed wrong is refused; the joiner lists the host's game once, and nothing from a PC on another network, a code that isn't its
## sender's, a malformed or oversized answer, another protocol or a full game; a game no longer heard greys, then goes; the host stops
## answering once its friend is here (one friend), its host_waiting carries the code and the LAN log never does; join(code) calls the
## code's address. --negative-control: with the answer checks off (NetDiscovery.checkOff) the bad answers are listed.
## Play again and leave (step 5): after a KO both press Play again (one first: the other's card says so) and the next match starts on
## both PCs with a new seed, and agrees; with one PC's "again" lost, the other PC's next-round hello starts it; a PC that leaves after
## the match shows friend_left on the other, which can't start a rematch alone; a PC that leaves mid-match shows gone there and hands its side to the
## computer at once. --negative-control: with hellos of another round not told apart (NetHandshake.roundBlind), the rematch whose
## "again" was lost fails.
## Play again with each PC's next match built over frames, as a planet loads: the joiner presses first and the host takes 1.5 s, then 19 s, longer to build, in one step with
## no frame in it (and the 19 s over frames too); the joiner takes longer; the one "again" of whichever pressed second is lost; and a host that dies after its press. Both start
## the next match with the first one's input wait, each hears "starting" for it (UI closes its match-over card on that), a lost "again" holds neither PC back, and a joiner
## waits 100 s for a silent host but not 125. --negative-control: with the
## 15 s counted from the first call (NetLan.rematchWaitOld) the joiner gives up; with "again" said once (NetLan.againOnce) both PCs wait for good; with the rematch measuring
## the link again (NetLan.rematchMeasures) its input wait grows.
## Play again on an end that is taken back (docs/net/own-ending.md): one PC goes quiet, the other's match ends on a guess and its player presses Play again, then
## the late inputs undo the end. On either PC: the press is taken back there, the other PC never hears of it, UI is told, and the guess isn't saved as the match's
## end; when the match really ends, the friend's Play again alone starts nothing, and both presses do. The same press on an end that stands is kept, and sent once
## it's sure. --negative-control: with the rule before it (NetLan.againLoose), the friend's press alone must start the next match.
## Pile-On for two with Orb's trial switches (NetTrial.pileOnSetup, apply(true, true)), as Orb's build plays it over the network: the host
## offers the LAN folder's setup with the trial's keys and "horde": true and the joiner adopts it; both seats are people, played by the
## network checks' bots (NetBot, its trial presses on, brawling near the start), with every trial switch on, the Pile-On only ones too (the kept
## target, the roof send, the pack landing, the fall flight). On lan and p120: both PCs play the
## Pile-On, at least 1,200 ticks, the digests match at every checkpoint and so does the full SimHash at every checkpoint both PCs hold; on
## lan, kept-target changes, ballistic shots, felled bodies' landings and felled bodies flying on outside their places happened, and on p120 a
## flying body crossed a rollback (NetTrial.Flights). Orb's state has the juggle on (pile_juggle): a body a heavy fells is broken open and
## juggled (DirHorde._break), so a roof send comes only from a heavy break whose launch picks ROOF SMASH (the pack landing holds back a juggled
## body's landing as a felled one's: WorldBrunt.packScope, World's b79775e46). So the same Pile-On is played once more on lan with the juggle off by the
## host's setup (PILE_ON_NO_JUGGLE, which the joiner adopts): the PCs agree as above, and every kind of NetTrial.NEEDS_PILE_ON happened, roof sends
## into a house among them; each run says whether its match had the juggle (S.jugOn). With the roof send, the pack landing, then the fall flight
## off on the second PC from the start (a build without that trial row), the hello is refused on UI's "files" card and no match starts: the first
## two are part of World's data hash, the fall flight of horde.json's, which a Pile-On's data hash folds. --negative-control: with the kept target
## off on the second PC alone (its ticks run with the data's switch off, as a PC whose build differs), then the ballistic shots, then the roof send,
## the pack landing and the fall flight once the match is running, the row must find the PCs out of step (in PILE_ON_CONTROL_FRAMES). The fall flight
## is played with the juggle off by the setup: its test lever (DirHorde.noCarryForTests) holds the carry at a fall (DirHorde._fell), not the one at
## a juggle's break.
## The far flat out (Encounter's DirHorde.circlePush): the same Pile-On with the bots flying flat out away from the pack twice (NetBot.roam), on lan and
## p120: the digests and the full SimHash match at every checkpoint, and a circling body was beyond play.farBh (so the switch acted). --negative-control:
## with it off on the second PC from PILE_ON_BREAK_FROM, the row must find the PCs out of step.
## The eased entrance (Encounter's DirHorde._easeIn, play.entryEaseTicks at Tools' row's value) is on in every Pile-On row: on lan, arriving bodies eased their
## stops (NetTrial.NEEDS_PILE_ON's "eased"), and on p120 a rollback restored a state with a body in its eased entrance (NetTrial.Flights.eased). A PC whose
## build has it at 0 is refused at the hello. --negative-control: with it at 0 on the second PC from PILE_ON_BREAK_FROM, the row must find the PCs out of step.
## The friend gone from a Pile-On (frame 600, on lan): no error, the match goes on, their fighter leaves the field (the director empties a computer's
## seat), the run is still going, and the title, the log and the banners say this player plays on alone, none that the computer plays.
## Verdict line: LAN: N check(s) failed

var fails: int = 0
var ticks: int = 1200
const PILE_ON_SEED: int = 2       # the Pile-On rows' match and bots: in a straight 1,300 ticks, 6 roof sends, each into a house (the first at tick 157), 35 landings of felled bodies, 111 kept-target changes and 55 ballistic shots
const PILE_ON_FRAMES: int = 1320  # 1,200 ticks of play and the hello's frames before them
const PILE_ON_CONTROL_FRAMES: int = 360   # the control's: its breaks put the PCs out of step well before the end
const PILE_ON_BREAK_FROM: int = 60        # the frame the control turns the last three switches off at: past the hello, which refuses them off from the start
const PILE_ON_NO_JUGGLE: Dictionary = {"juggle": false}   # the host's setup keys for the rows played with the juggle off (SimJuggle.onFor reads the setup's "juggle" first)
const PILE_ON_JUGGLE_RARE: Array = ["roofs", "roofHits"]  # NEEDS_PILE_ON kinds the juggle-on lan run may lack (a heavy break's launch rarely picks ROOF SMASH); the juggle-off run must have them
const FAR_ROAM: Array = [[200, 440], [700, 940]]   # the far flat out rows: the bots' flights away, 4 s each, in their own ticks (NetBot.roam)
const FAR_FRAMES: int = 1100              # ... the rows' frames: both flights and the pack's return after the second
const FAR_CONTROL_FRAMES: int = FAR_FRAMES   # ... the control's: both flights, as the rows (with the eased entrance on, the first flight alone left no body
                                          # beyond farBh: the arrivals come later, and the switch never acted)


## The second PC's transport playing a broken or hostile peer (CD-10): a huge delay in its hello, one packet handing a slot that doesn't exist to
## the AI, or a flood of inputs far ahead. Through the codec, as a real link's bytes.
class Hostile extends NetLinkTransport:
	var mode: String = ""
	var fromFrame: int = 0
	var floodN: int = 0
	var bad: int = 0

	func send(now: float, pk: Dictionary) -> void:
		if mode == "delay" and str(pk.get("hs", "")) == "hello":
			pk = pk.duplicate()
			pk["delay"] = 100000
			bad += 1
		elif pk.has("from") and int(pk.get("frame", 0)) >= fromFrame:
			if mode == "slot" and bad == 0:
				pk = pk.duplicate()
				pk["ai"] = [[200, int(pk.frame) + 4]]
				bad += 1
			elif mode == "flood":
				super.send(now, pk)
				for i in range(floodN):
					var f: Dictionary = pk.duplicate()
					var ins := PackedInt64Array()
					ins.resize(255)
					f["inputs"] = ins
					f.erase("words")
					f["first"] = int(pk.frame) + 5000 + bad * 255
					bad += 1
					super.send(now, f)
				return
		super.send(now, pk)


class Stand:
	var S: SimState
	var setup_used: Dictionary


## A link that loses the first `again` given to it (a Wi-Fi drop): the second to press Play again says it once.
class Lossy extends NetLinkTransport:
	var loseAgain: int = 0
	var lost: int = 0

	func send(now: float, pk: Dictionary) -> void:
		if loseAgain > 0 and str(pk.get("hs", "")) == "again":
			loseAgain -= 1
			lost += 1
			return
		super.send(now, pk)


## A player: light every 23 ticks, and it stays pressed until the tick says it went, as the hub's edges do.
class Player:
	var waiting: bool = false
	var made: int = 0
	var sent: int = 0
	var t: int = 0
	var slot: int = 0
	var mute: bool = false   # presses nothing: the trade rows, so a player's body acts only on its own player's presses
	var turned: bool = false   # holds the other way (the taken-back rows: what the late PC's player did, which the other PC didn't know)

	func intent() -> SimIntent:
		t += 1
		if not waiting and not mute and t % 23 == 11 + slot:
			waiting = true
			made += 1
		var i := SimIntent.new()
		i.mx = 1.0 if (slot == 0) != turned else -1.0
		i.light = waiting
		i.lightHeld = waiting
		return i


## A player of the duel rows: nothing but its own throws in the first match. throws: [from, let go, way] in its session's ticks; the right stick toward the other, held, then let go.
class Thrower extends Player:
	var lan: NetLan
	var throws: Array = []

	func intent() -> SimIntent:
		var i := SimIntent.new()
		if lan.rematches > 0 or lan.net == null or lan.net.session == null:
			return i
		var f: int = lan.net.session.frame
		for w in throws:
			if f >= int(w[0]) and f <= int(w[1]):
				i.rsDir = SimStrikeRead.RIGHT if float(w[2]) > 0.0 else SimStrikeRead.LEFT
				i.rsLevel = 3 if f >= int(w[0]) + 60 or f == int(w[1]) else 0
				i.rsStart = f == int(w[0])
				i.rsHeld = f < int(w[1])
				i.rsRelease = f == int(w[1])
		return i


func ok(c: bool, s: String) -> void:
	if not c:
		fails += 1
		print("FAIL  " + s)


func _run(pname: String, freezeRule: bool, keepOut: bool, askDelay: int = 0, twoFights: bool = false, entered: bool = true, slots: bool = true, tradeAt: int = -1, follow: bool = true, kos: Array = [], watch: bool = true, together: bool = false, pauseAt: int = -1, pauseFor: int = 0, opts: Dictionary = {}) -> Dictionary:
	var stallEvery: int = int(opts.get("stallEvery", 0))   # the second PC hitches: the last stallFor frames of every stallEvery run no tick, then the game loop catches up (up to 6 ticks a frame)
	var stallFor: int = int(opts.get("stallFor", 0))
	var pauseEvery: int = int(opts.get("pauseEvery", 0))   # the second PC's game paused pauseLen frames in every pauseEvery (idle() each frame), so some pause meets a late input
	var pauseLen: int = int(opts.get("pauseLen", 0))
	var pure: bool = bool(opts.get("pure", false))   # no scripted hit-stops: the inputs are the whole match, so a saved replay can reproduce it
	var breakAt: int = int(opts.get("breakAt", -1))   # the second PC's state broken after every run of this tick (one RNG bit): out of step
	var goneUntil: int = int(opts.get("goneUntil", -1))   # ... and back from this frame: a quiet spell, not gone
	var hostFrom: int = int(opts.get("hostFrom", 0))   # the first PC (the host) runs no frame before this one: the joiner is seen calling
	var warnUntil: int = int(opts.get("warnUntil", -1))   # the second PC needs its player to read the warning: accept_warning() at this frame
	var rfOff: Array = opts.get("rfOff", [-1, -1])   # [which PC, the frame until which its Reduce flashing is off] (Legal RL-362)
	var rfSeen: Array = []   # the frame before: [the first PC's session started, the second's, the first PC's state, the second's]
	var koAt: int = int(opts.get("koAt", -1))   # the first match ends at this tick: the second fighter KO'd (a Pile-On: the run over, _finish), on every run of the tick (a rematch doesn't repeat it)
	var koOver: int = int(opts.get("koOver", 2))   # ... how a Pile-On ends there: 2 both players down, 1 the waves cleared
	var again: Array = opts.get("again", [-1, -1])   # the frame each PC presses Play again
	var leaveAt: Array = opts.get("leave", [-1, -1])   # [which PC, the frame it leaves]
	var at: Dictionary = opts.get("at", {})   # frame -> func(lans, players) -> void, called as that frame starts
	# [tick, which PC's player]: that player is KO'd (a Pile-On: both go down) before this tick unless he is turned on it (Player.turned). A rule of the tick's own input, so a PC that doesn't
	# have the input yet guesses, and both PCs agree once it does. Read as the match runs: a row sets the tick from `at`.
	var guess: Array = opts.get("guess", [-1, -1])
	var warnSeen: Array = []   # at warnUntil: [the first PC's session started, the second's, the first PC's state, the second's]
	var goneAt: int = int(opts.get("goneAt", -1))   # the second PC is gone from this frame: no tick, nothing sent
	var gonePc: int = int(opts.get("gonePc", 1))   # ... or the first
	var hostile: Hostile = null
	var bots: Array = []   # with opts.bots (a seed): the network checks' bots (NetBot) play instead of the light-pressers, one a PC, as in the rollback checks
	var flights: Array = opts.get("flights", [])   # one NetTrial.Flights a PC: its rollbacks a flying body crossed
	var tallyC = opts.get("tally", null)   # a Dictionary: the first PC's trial events, each new tick's (NetTrial.tally)
	var differ: Dictionary = opts.get("differ", {})   # {pc, off, on[, from]}: that PC's ticks run with a switch off (off() before, on() after), as a PC whose build differs; from: from this frame on
	var prof: Dictionary = NetLoopback.PROFILES[pname]
	var ab := NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 21)
	var ba := NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 23)
	var clockMs: Array = [0.0]
	var lans: Array = []
	var players: Array = []
	var live: Array = [{}, {}]
	var setup: Dictionary = {"v2": [true, true, true, true], "assists": [[], [], [], []], "intro": false, "fights": 2, "horde": false} if twoFights else {"v2": [true, true], "assists": [[], []], "intro": false}   # two fights name no horde, which has no two-fight form (as NetLan.SETUP2); the 1v1 plays the switch's
	if not kos.is_empty() or together:
		setup["cross"] = true
	if together:
		setup["outside"] = true   # NetLan.SETUP2X's key; until the sim reads it, forced
	DirOutside.setForce(1 if together and not NetLan.outsideKeyed() else -1)
	var aiNow: Dictionary = NetLan.AI2 if twoFights else NetLan.AI
	var offerOn: bool = opts.has("offer")   # PROTO 10: the host's match is offered.seed and offered.setup; the joiner starts from NetLan's and adopts
	for k in range(2):
		var st := Stand.new()
		st.S = SimCore.createSim()
		var mySeed: int = int(opts.offer.seed) if offerOn and k == 0 else NetLan.SEED
		var mySetup: Dictionary = (opts.offer.setup as Dictionary).duplicate(true) if offerOn and k == 0 else setup
		SimCore.newMatch(st.S, mySeed, aiNow, mySetup)
		if together and not pure:   # crosswise inside the first pair, each enemy of the other fight nearer to a player than his own rival, so the fights meet at once
			var way: float = signf(SimWrap.sdx(st.S.fighters[0].x, st.S.fighters[1].x))
			st.S.stage.fights[1].fighters[1].x = SimWrap.wrap(st.S.fighters[0].x + way * 150.0)
			st.S.stage.fights[1].fighters[0].x = SimWrap.wrap(st.S.fighters[1].x - way * 150.0)
		st.setup_used = mySetup
		var l := NetLan.new(st, {"lan-2v2": true} if twoFights else {})
		l.entered = entered
		l.watchPartner = watch
		l.sayTitle = false
		l.freezeRule = freezeRule
		l.keepOut = keepOut
		l.followInIdle = bool(opts.get("followInIdle", true))
		l.handOver = bool(opts.get("handOver", true))
		l.saveDir = String(opts.get("saveDir", ""))
		l.dropAfter = float(opts.get("dropAfter", NetLan.DROP_MS))
		if opts.has("disc") and k == 0:   # the host answers discovery on an in-memory home network while it waits (step 4)
			l.disc = NetDiscovery.new((opts["disc"] as NetDiscovery.Bus).join("192.168.1.20"), "192.168.1.20")
			l.disc.hosting = true
		if opts.has("log") and k == 0:
			l.args["lan-log"] = String(opts["log"])
		l.clock = func() -> float: return clockMs[0]
		l.local = k
		l.seed = mySeed
		var key: String = NetHandshake.keyOf(mySeed, aiNow, mySetup)
		var link: NetTransport = NetLinkTransport.new(ab if k == 0 else ba, ba if k == 0 else ab, true)
		if k == 1 and opts.has("hostile"):
			hostile = Hostile.new(ba, ab, true)
			hostile.mode = String(opts["hostile"])
			hostile.fromFrame = int(opts.get("hostileFrom", 200))
			hostile.floodN = int(opts.get("floodN", 0))
			link = hostile
		l.net = NetHost.new(link, st.S, k, key, NetDelay.device(1.0), l.pad)
		l.adoptOffers = offerOn and k == 1
		if opts.has("assists"):
			var said = (opts.assists as Array)[k]   # what this PC's input hub would say for its player
			l.assistsFn = func(_slot: int): return said
		if opts.has("push"):
			var way = (opts.push as Array)[k]
			l.pushFn = func(_slot: int): return way
		l.shareMatch(k == 0)
		if opts.has("quietAgain") and k == 0:
			l.sendAgain = false
		if k == int(rfOff[0]):
			var offUntil: float = float(rfOff[1]) * 1000.0 / 60.0
			l.mayPlayFn = func() -> bool: return clockMs[0] > offUntil   # a joiner whose saved setting is off, until its game holds it on
		if warnUntil >= 0 and k == 1:
			l.needWarning = true
			l.holdForWarning()
		if askDelay > 0 and k == 1:
			l.net.hs.opts = {"minDelay": askDelay}
		var kk: int = k
		l.net.configure = func(sess: NetSession) -> void:
			l.setUp(sess)
			if opts.has("struggle"):
				for sf in l.gameHost.S.fighters:
					sf.ki = 100.0   # enough for a signature each, on both PCs before the first tick
			if not slots:
				sess.slotOf = []
			sess.followBodies = follow
			if not flights.is_empty():
				var SS: SimState = sess.S   # the state, not the session: a session whose own hook holds it is never freed
				sess.onRollback = func(s: int, f: int) -> void: flights[kk].rolledBack(SS, s, f)
			var usedIn: Array = sess.used   # what each tick runs with, a guess or the player's own (not the session: its own hook would keep it alive)
			sess.beforeTick = func(S: SimState, t: int) -> void:
				if not flights.is_empty():
					flights[kk].before(S, t)
				if opts.has("stage") and l.rematches == 0:
					(opts["stage"] as Callable).call(S, t)
				if tradeAt >= 0 and t >= tradeAt and NetSession.slotNow(S, 0) == 0:
					tradePartners(S)   # at the first quiet tick from tradeAt; the state says whether it's done, so every run agrees
				for e in kos:   # [tick, who falls, to whom], on every run of the tick
					if t == int(e[0]):
						var D = _body(S, String(e[1]))
						if not D.out:
							var was: int = S.stage.cur
							SimStage.enter(S, SimStage.fightOf(S, D))
							SimDamage.ko(S, D, _body(S, String(e[2])))
							SimStage.enter(S, was)
				if int(guess[0]) >= 0 and t == int(guess[0]) and l.rematches == 0 and S.stage == null:
					var who: int = int(guess[1])
					if (SimIntent.unpack(int(usedIn[who][t])).mx > 0.0) == (who == 0):   # not turned
						_finish(S, who)
				if koAt >= 0 and t == koAt and l.rematches == 0 and S.stage == null:
					_finish(S, 1, koOver)
				if t % 97 == 50 and not pure:
					S.dirS.stop = 12.0 * SimConst.DT   # a hit-stop on both peers on every run of the tick, so the rule has freezes to meet; with two fights, in both, whichever S holds
					if S.stage != null:
						for r in S.stage.fights:
							if r.dirS != null:   # the record of the fight in S holds a blank
								r.dirS.stop = 12.0 * SimConst.DT
			sess.perturb = func(S: SimState, t: int) -> void:
				if opts.has("note") and l.rematches == 0:
					(opts["note"] as Callable).call(kk, S, t)
				if kk == 1 and t == breakAt:
					S.rng.a ^= 1
				live[kk][t] = S.stage.fights[1].T if twoFights and kk == 1 and S.stage.cur == 0 else S.T   # what the clock of this PC's fight read after tick t: it doesn't move on a frozen one
		lans.append(l)
		var p: Player = Player.new()
		if opts.has("throws"):
			var th := Thrower.new()
			th.lan = l
			th.throws = (opts["throws"] as Array)[k]
			p = th
		if opts.has("struggle"):
			var sg := Struggler.new()
			sg.lan = l
			sg.fireAt = int(opts.struggle)
			sg.second = k == 1
			p = sg
		p.slot = k
		p.mute = tradeAt >= 0 and k == 1
		players.append(p)
	if opts.has("bots"):
		for k in range(2):
			bots.append(NetBot.new(int(opts.bots), k))
	var fx: Array = [0, 0]
	var ownAt: Array = [{}, {}]     # tick -> the events of this PC's own fight that tick, as its game drained them
	var otherAt: Array = [{}, {}]   # tick -> the events in the other fight's record after the frame that ran it
	var wrongFight: int = 0
	var ownLive: Array = [0, 0]      # frames that began (before the tick, where the game draws) with S off the PC's own player's fight while he stands
	var partnerAt: int = -1          # the first PC's frame when it first held his partner's fight, his player out
	var crossAt: int = -1            # the first PC's frame when his fight's KO clock first read NetLan.PARTNER_AT, his player out
	var paused: int = 0
	var waitRun: Array = [0, 0]      # the first PC's time sync: the current and the longest run of frames in a row that waited
	var stalled: int = 0
	var banners: int = 0            # the first PC's game: banners about a gone PC
	var bannerTexts: Dictionary = {}   # ... and their words
	var pause := {"titles": {}, "sentDuring": 0, "frameAt": -1, "frameAfter": -1}   # with pauseAt: what the first PC's title said during the pause, the packets the paused one sent, the first PC's frame at its start and end
	var outside: Dictionary = {}   # with together: blows from outside seen by the first PC, "start", "hit", "whiff" -> count
	var actedBefore: float = -1.0e9
	var traded: int = -1
	for frame in range(ticks):
		clockMs[0] += 1000.0 / 60.0
		if at.has(frame):
			(at[frame] as Callable).call(lans, players)
		for kk2 in range(2):
			if frame == int(again[kk2]):
				var ch: Array = opts.get("choices", [["", ""], ["", ""]])[kk2]   # [the fighter this PC's card picks, its ground]; "" leaves it
				if str(ch[0]) != "":
					lans[kk2].set_fighter(str(ch[0]))
				lans[kk2].play_again(str(ch[1]))
		if int(leaveAt[0]) >= 0 and frame == int(leaveAt[1]):
			lans[int(leaveAt[0])].leave()
		if frame == int(rfOff[1]) - 1:
			rfSeen = [lans[0].net.session != null, lans[1].net.session != null, String(lans[0].netState(clockMs[0]).state), String(lans[1].netState(clockMs[0]).state)]
		if frame == warnUntil:
			warnSeen = [lans[0].net.session != null, lans[1].net.session != null, String(lans[0].netState(clockMs[0]).state), String(lans[1].netState(clockMs[0]).state)]
			lans[1].accept_warning()
		for k in range(2):
			var S: SimState = lans[k].gameHost.S
			if twoFights and lans[k].net != null and lans[k].net.session != null:
				var own: int = NetSession.slotNow(S, NetLan.SLOTS2[k])
				if not NetLan.bodyAt(S, own).out and S.stage.cur != own / 2:
					ownLive[k] += 1
				if k == 0 and partnerAt < 0 and NetLan.bodyAt(S, own).out:
					var g = NetLan.gameOf(S, own / 2)
					if crossAt < 0 and g != null and g.ko != null and float(g.koT) >= NetLan.PARTNER_AT:
						crossAt = lans[0].net.session.frame
					if S.stage.cur != own / 2:
						partnerAt = lans[0].net.session.frame
			if k == 1 and pauseEvery > 0 and frame > 60 and frame % pauseEvery < pauseLen:
				lans[1].idle()
				paused += 1
				continue
			if int(leaveAt[0]) == k and frame > int(leaveAt[1]) + NetLan.BYE_FRAMES:
				continue   # it has left and closed
			if k == 0 and frame < hostFrom:
				continue   # the host hasn't started yet
			if k == gonePc and goneAt >= 0 and frame >= goneAt and (goneUntil < 0 or frame < goneUntil):
				continue   # this PC is gone
			var reps: int = 1
			if k == 1 and stallEvery > 0 and stallFor > 0 and frame > 0:
				var ph: int = frame % stallEvery
				if ph >= stallEvery - stallFor:
					stalled += 1
					continue   # the second PC's frame is stuck: no tick, nothing sent
				if ph == 0:
					reps = mini(stallFor + 1, 6)   # the game loop's catch-up after it (SimHost.advance: acc += min(0.1, frame))
			var before: int = lans[k].net.session.frame if lans[k].net != null and lans[k].net.session != null else -1
			var w0: int = lans[k].net.waits if lans[k].net != null else 0
			if k == 1 and pauseAt >= 0 and frame >= pauseAt and frame < pauseAt + pauseFor:
				var out0: int = lans[1].net.tr.pktOut
				lans[1].idle()
				pause.sentDuring += lans[1].net.tr.pktOut - out0
				if frame == pauseAt:
					pause.frameAt = lans[0].net.session.frame
				if frame == pauseAt + pauseFor - 1:
					pause.frameAfter = lans[0].net.session.frame
				continue
			if k == 0 and pauseAt >= 0 and frame >= pauseAt + 60 and frame < pauseAt + pauseFor:
				pause.titles[lans[0]._state] = int(pause.titles.get(lans[0]._state, 0)) + 1
			if not differ.is_empty() and int(differ.pc) == k and frame >= int(differ.get("from", 0)):
				differ.off.call()
			for rr in range(reps):
				if lans[k].tick(players[k].intent() if bots.is_empty() else NetSession.intentOf(bots[k].next(), bots[k].word)):
					if players[k].waiting:
						players[k].waiting = false
						players[k].sent += 1
			if not differ.is_empty() and int(differ.pc) == k and frame >= int(differ.get("from", 0)):
				differ.on.call()
			if k == 0 and lans[0].net != null:
				waitRun[0] = waitRun[0] + 1 if lans[0].net.waits > w0 else 0
				waitRun[1] = maxi(waitRun[1], waitRun[0])
			if twoFights and lans[k].net.session != null and S.stage.cur != lans[k].viewSlot(S) / 2:
				wrongFight += 1
			if tradeAt >= 0 and k == 0 and traded < 0 and lans[0].net.session != null and NetSession.slotNow(S, 0) != 0:
				traded = lans[0].net.session.frame
				actedBefore = S.fighters[lans[0].hubSlot].lastAtkT
			if k == 0:
				for e in S.out.fx:
					if str(e.type) == "banner" and (str(e.text).begins_with("THE OTHER PC") or str(e.text).begins_with("THE COMPUTER PLAYS") or str(e.text).begins_with("YOU PLAY ON")):
						banners += 1
						bannerTexts[str(e.text)] = true
			fx[k] += S.out.fx.size()
			var sess: NetSession = lans[k].net.session
			if together and k == 0 and sess != null and sess.frame > before and before >= 0:
				for o in [S.out] + S.stage.fights.map(func(f): return f.out):
					for e in o.fx:
						if str(e.type) == "cue" and str(e.kind) == "outside":
							outside[str(e.text)] = int(outside.get(str(e.text), 0)) + 1
			if twoFights and sess != null and sess.frame > before and before >= 0:
				ownAt[k][sess.frame - 1] = S.out.fx.size()
				otherAt[k][sess.frame - 1] = S.stage.fights[1 - S.stage.cur].out.fx.size()
			if tallyC is Dictionary and k == 0 and sess != null and sess.frame > before and before >= 0:
				NetTrial.tally(S, tallyC)
			S.out.feed.clear()
			S.out.fx.clear()
	DirOutside.setForce(-1)
	return {"rf": rfSeen, "warn": warnSeen, "lans": lans, "players": players, "fx": fx, "live": live, "wrongFight": wrongFight, "traded": traded, "actedBefore": actedBefore, "ownAt": ownAt, "otherAt": otherAt, "outside": outside, "pause": pause,
		"ownLive": ownLive, "partnerAt": partnerAt, "crossAt": crossAt, "waitRun": waitRun[1], "stalled": stalled, "paused": paused,
		"banners": banners, "bannerTexts": bannerTexts.keys(), "hostile": hostile}


## With two fights and no rollbacks: what each PC found in the other fight's record, tick by tick, against what the other PC's game drained from its own fight. [ticks compared, ticks that differ, events seen]
func _otherSeen(r: Dictionary, k: int) -> Array:
	var n: int = 0
	var bad: int = 0
	var seen: int = 0
	for t in r.otherAt[k]:
		if r.ownAt[1 - k].has(t):
			n += 1
			seen += int(r.otherAt[k][t])
			if int(r.otherAt[k][t]) != int(r.ownAt[1 - k][t]):
				bad += 1
	return [n, bad, seen]


func _pressesIn(sess: NetSession, k: int) -> Array:
	var ts: Array = []
	for t in sess.inputs[k]:
		if SimIntent.unpack(sess.inputs[k][t]).light:
			ts.append(int(t))
	return ts


## A press on tick t of a run: did tick t's clock stand still? The first tick of a freeze counts as frozen.
func _lost(sess: NetSession, k: int, live: Dictionary) -> int:
	var n: int = 0
	for t in _pressesIn(sess, k):
		if live.has(t) and live.has(t - 1) and live[t] == live[t - 1]:
			n += 1
	return n


static func _body(S: SimState, key: String):
	return SimStage.bodies(S).filter(func(f): return f.keys == key)[0]


## The two players change fights (with hits across fights on, a trade is between partners only).
static func tradePartners(S: SimState) -> bool:
	var bs: Array = SimStage.bodies(S)
	return SimStage.trade(S, bs.filter(func(f): return f.keys == "p1")[0], bs.filter(func(f): return f.keys == "p3")[0])


## With two fights: when the fighter this PC plays last asked for a blow, read from the fight in S's fields.
func _acted(l: NetLan) -> float:
	return l.gameHost.S.fighters[l.hubSlot].lastAtkT


## A 1v1 on lan with the second PC's state broken at tick 300: [found on PC 0, found on PC 1, PC 0's report, PC 1's report, both marked desync].
func _outOfStep() -> Array:
	var dir: String = OS.get_user_data_dir().path_join("lan_check_outofstep")
	DirAccess.make_dir_recursive_absolute(dir)
	var keepT: int = ticks
	ticks = 600
	var r := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"pure": true, "saveDir": dir, "breakAt": 300})
	ticks = keepT
	var found: Array = [not r.lans[0].net.session.desync.is_empty(), not r.lans[1].net.session.desync.is_empty()]
	var files: Array = [r.lans[0].desyncReport, r.lans[1].desyncReport]
	var marked: bool = true
	MatchRecorder.flush()   # a saved file is written by a worker thread
	for fn in files:
		var j = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(fn))) if fn != "" else null
		marked = marked and j is Dictionary and (j.get("marks", []) as Array).any(func(m): return m is Dictionary and String(m.get("tag", "")) == "desync")
	var saw: Array = []
	for k in range(2):
		saw.append((r.lans[k].stateLog as Array).any(func(x): return String(x.state) == "out_of_step" and bool(x.get("saved", false))))
	_close(r)
	return [found[0], found[1], String(files[0]), String(files[1]), marked, saw[0] and saw[1]]
const OFFER: Dictionary = {"seed": 4242, "setup": {"v2": [true, true], "assists": [[], []], "intro": false, "horde": false, "touch": 1}}   # the host's own match for the offer rows: another seed and touch-down (another ring, so another world) than the joiner's. Not a Small planet yet: on it a first build and a later one in a process lay lake record 18 apart (World's, reported 2026-12-02), and the worlds would rightly be refused


## PROTO 10: the joiner adopts the host's match (OFFER) and the match plays and agrees; then hostile offers are refused, each before
## anything is built.
func _offerRows() -> void:
	var r := _run("lan", true, true, 0, false, true, true, -1, true, [], true, false, -1, 0, {"offer": OFFER})
	var a: NetLan = r.lans[0]
	var b: NetLan = r.lans[1]
	var sa: NetSession = a.net.session
	var sb: NetSession = b.net.session
	print("  offer: the joiner adopted seed %d and touch-down %s (its own were %d and the default); %d buildings on both; checkpoints matched %d; failed '%s' and '%s'" % [b.seed, str(b.gameHost.setup_used.get("touch", "")), NetLan.SEED, b.gameHost.S.buildings.size(), sa.checksMatched if sa != null else -1, a.net.hs.failed.left(40), b.net.hs.failed.left(40)])
	ok(b.net.hs.adopted and b.seed == int(OFFER.seed) and JSON.stringify(b.gameHost.setup_used, "", true) == JSON.stringify(a.gameHost.setup_used, "", true) and b.net.hs.matchKey == a.net.hs.matchKey,
		"offer: the joiner built the host's match (its seed, setup and match key)")
	var same: int = 0
	var diff: int = 0
	if sa != null and sb != null:
		sa.hashesDone()
		sb.hashesDone()
		var hb: Dictionary = {}
		for c in sb.hashFinal:
			hb[int(c[0])] = String(c[1])
		for c in sa.hashFinal:
			if hb.has(int(c[0])):
				if hb[int(c[0])] == String(c[1]):
					same += 1
				else:
					diff += 1
	print("  offer: the full SimHash at %d checkpoints both PCs hold: %d the same, %d not" % [same + diff, same, diff])
	ok(sa != null and sb != null and sa.desync.is_empty() and sb.desync.is_empty() and sa.checksMatched > 0 and same > 0 and diff == 0,
		"offer: the adopted match plays and the PCs agree (digests matched at every checkpoint, and the full SimHash at every checkpoint both hold)")
	_close(r)
	var good: Dictionary = NetOffer.of(4242, {"p1": false, "p2": false}, OFFER.setup)
	ok(NetOffer.check(good) == "", "offer: a real offer passes the check")
	ok(NetOffer.check(_withSetup(good, "waves", 1)) == "" and NetOffer.check(_withSetup(good, "waves", 12)) == "" and NetOffer.check(_withSetup(good, "waves", 6.0)) == "",
		"offer: a host's wave count from 1 to 12 passes the check (rulings-2026-12-20 section 4)")
	var planet: Dictionary = _withSetup(good, "planet", 7)
	var ring: Dictionary = WorldRingPick.arenaOf(WorldRingPick.roundSpec([1.0, 0.0, 0.0], 2400, 0.3))
	NetOffer.kindsOverride = ["folded range"]   # World's list stands in: the rows don't turn on which kinds it holds
	ok([{"cols": 2400}, {"cols": 2400, "turn": true}, {"cols": 2400, "side": -1}, ring].all(func(shape): return NetOffer.check(_withSetup(planet, "arena", shape)) == ""),
		"offer: an arena of the game's own shapes passes the check (a ring's size, the turn, the side, a picked ring's centre and touch-down)")
	ok(NetOffer.check(_withSetup(good, "startKind", "folded range")) == "" and NetOffer.check(_withSetup(good, "startKind", "surprise")) == "",
		"offer: a kind of ground on World's list, and surprise, pass the check")
	var baked: Array = WorldStarts.bakedData().get("starts", []).filter(func(e): return e.has("arena"))
	var refused: Array = []
	for e in baked:   # World's baked starts: a host on one of these planets sends its arena, picked or not, where the starts are on
		var said: String = NetOffer.check(_withSetup(_withSetup(good, "planet", int(e.planet)), "arena", e.arena))
		if said != "":
			refused.append("planet %d: %s" % [int(e.planet), said])
	ok(not baked.is_empty() and refused.is_empty(), "offer: the arena of every start World has baked passes the check (%d planets; refused: %s)" % [baked.size(), "none" if refused.is_empty() else ", ".join(refused)])
	var odd: Array = [["no planet", _withSetup(good, "arena", ring)]]
	for shape in ["x", {}, {"cols": 2401}, {"cols": 592}, {"cols": 2400.5}, {"cols": 96000}, {"cols": 2400, "side": {}}, {"cols": 2400, "c": ring.c},
			{"cols": 2400, "c": ring.c.slice(0, 2), "t": ring.t}, {"cols": 2400, "c": "x", "t": ring.t}, {"cols": 2400, "c": ["zz", "zz", "zz"], "t": ring.t},
			{"cols": 2400, "c": [SimMathx.bits(NAN), ring.c[1], ring.c[2]], "t": ring.t}, {"cols": 2400, "c": [SimMathx.bits(0.0), SimMathx.bits(0.0), SimMathx.bits(0.0)], "t": ring.t}]:
		odd.append([JSON.stringify(shape), _withSetup(planet, "arena", shape)])
	for row in odd:
		var why: String = NetOffer.check(row[1])
		ok(why == "the ground", "offer: an arena of no shape is refused: %s (said '%s')" % [String(row[0]).left(90), why])
	for k in ["no such ground", "anywhere", "", 3, ["folded range"]]:
		var why: String = NetOffer.check(_withSetup(good, "startKind", k))
		ok(why == "the kind of ground", "offer: a kind of ground the game doesn't have is refused: %s (said '%s')" % [JSON.stringify(k), why])
	var stepped: Array = []   # every step the data's table holds, for each of the game's dials, and a whole number sent as a float
	for k in WorldDials.KEYS:
		var most: int = (WorldDials.data()[String(k).trim_prefix("dial").to_lower()] as Array).size() >> 1
		for step in range(-most, most + 1):
			stepped.append([k, step, NetOffer.check(_withSetup(good, k, step))])
		stepped.append([k, float(most), NetOffer.check(_withSetup(good, k, float(most)))])
	var shut: Array = stepped.filter(func(r): return String(r[2]) != "")
	ok(stepped.size() >= 18 and shut.is_empty(), "offer: every step of each planet dial in the data passes the check (%d tried; refused: %s)" % [stepped.size(), "none" if shut.is_empty() else str(shut)])
	var deep: Dictionary = good.duplicate(true)
	deep.setup["assists"] = [[[["x"]]]]
	var big: Dictionary = good.duplicate(true)
	for i in range(70):
		big.setup["k%d" % i] = i
	var bad: Array = [["no offer", null], ["the seed", _with(good, "seed", -1)], ["the seed", _with(good, "seed", 1.5)], ["the computer players", _with(good, "ai", {"p9": true})],
		["the planet size", _withSetup(good, "planetSize", "galaxy")], ["the ground", _withSetup(planet, "arena", {"cols": 2401})], ["the kind of ground", _withSetup(good, "startKind", "no such ground")], ["the setup's assists", deep], ["the setup", big], ["the fights", _withSetup(good, "fights", 3)], ["the waves", _withSetup(good, "waves", 0)], ["the waves", _withSetup(good, "waves", 13)], ["the waves", _withSetup(good, "waves", 2.5)], ["the waves", _withSetup(good, "waves", "6")], ["the setup's intro", _withSetup(good, "intro", "x".repeat(200))],
		# the planet's dials: a step past the data's table, a step that is no whole number, a dial the game doesn't have
		["the planet's dials", _withSetup(good, "dialClimate", 3)], ["the planet's dials", _withSetup(good, "dialCities", -3)], ["the planet's dials", _withSetup(good, "dialWater", 1000000000)],
		["the planet's dials", _withSetup(good, "dialClimate", 1.5)], ["the planet's dials", _withSetup(good, "dialClimate", "1")], ["the planet's dials", _withSetup(good, "dialClimate", true)],
		["the planet's dials", _withSetup(good, "dialClimate", null)], ["the planet's dials", _withSetup(good, "dialClimate", [1])], ["the planet's dials", _withSetup(good, "dialClimate", {"step": 1})],
		["the planet's dials", _withSetup(good, "dialWeather", 0)], ["the planet's dials", _withSetup(good, "dialclimate", 1)], ["the setup's dialClimate", _withSetup(good, "dialClimate", NAN)],
		["the setup's keys", _withSetup(good, "a friend's PC", "x".repeat(200))]]   # a key the game doesn't know is not named in the log
	for row in bad:
		var built: Array = [0]
		var hs := NetHandshake.new("k", NetDelay.device(1.0))
		hs.adopt = func(_o) -> String:
			built[0] += 1
			return ""
		var sink := NetLinkTransport.new(NetLoopback.Link.new(0.0, 0.0, 0.0, 1), NetLoopback.Link.new(0.0, 0.0, 0.0, 2), true)
		var pk: Dictionary = {"hs": "hello", "v": NetHandshake.PROTO, "match": "k", "delay": 2, "got": false}
		if row[1] != null:
			pk["offer"] = row[1]
		hs.take(0.0, pk, sink)
		ok(hs.failed == NetHandshake.OFFER_REFUSED and hs.failReason == "files" and hs.offerWhy == String(row[0]) and built[0] == 0 and not hs.adopted,
			"offer: refused before anything is built: %s (said '%s')" % [row[0], hs.offerWhy])
	print("  offer: %d hostile offers refused before anything was built" % bad.size())
	NetOffer.kindsOverride = []


static func _with(o: Dictionary, k: String, v) -> Dictionary:
	var c: Dictionary = o.duplicate(true)
	c[k] = v
	return c


static func _withSetup(o: Dictionary, k: String, v) -> Dictionary:
	var c: Dictionary = o.duplicate(true)
	c.setup[k] = v
	return c


## The states a clean pair raises (UI's net_state, docs/ui/lan-cards.md section 8).
func _statesOf(r: Dictionary) -> void:
	var h: Array = (r.lans[0].stateLog as Array).map(func(x): return String(x.state))
	var j: Array = (r.lans[1].stateLog as Array).map(func(x): return String(x.state))
	print("  states: the host %s; the joiner %s" % [str(h), str(j)])
	ok(_inOrder(h, ["host_waiting", "host_ready", "starting", "off"]) and _inOrder(j, ["join_ready", "starting", "off"]),
		"states: the host waits, hears its friend and starts; the joiner is ready and starts (on the loopback the host answers within its first frame)")


static func _inOrder(have: Array, want: Array) -> bool:
	var i: int = 0
	for s in have:
		if i < want.size() and s == want[i]:
			i += 1
	return i == want.size()


func _warnRun() -> Dictionary:
	var keepT: int = ticks
	ticks = 600
	var r := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"warnUntil": 240})
	ticks = keepT
	return r


## The other states: the warning, a quiet friend, a gone one, a paused one, and the reasons a hello fails or a PC can't play.
func _stateRows() -> void:
	var w: Dictionary = _warnRun()
	var s0: NetSession = w.lans[0].net.session
	print("  states, the warning: at frame 240 sessions %s and %s, states %s and %s; then checkpoints matched %d" % [w.warn[0], w.warn[1], w.warn[2], w.warn[3], s0.checksMatched if s0 != null else -1])
	ok(w.warn.size() == 4 and not w.warn[0] and not w.warn[1] and w.warn[2] == "host_ready" and w.warn[3] == "join_warning" and s0 != null and w.lans[1].net.session != null and s0.checksMatched > 0 and s0.desync.is_empty(),
		"states: the joining PC holds at join_warning (the host at host_ready) until its player accepts, then the match starts and agrees")
	var jw: Array = (w.lans[1].stateLog as Array).filter(func(x): return String(x.state) == "join_warning")
	ok(not jw.is_empty() and jw[0].match.has("planet_size") and String(jw[0].match.you) != "" and String(jw[0].match.friend) != "",
		"states: join_warning carries the match for the warning card (%s)" % (str(jw[0].match) if not jw.is_empty() else "none"))
	_close(w)
	var keepT: int = ticks
	ticks = 300
	var c := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"hostFrom": 30})
	var cj: Array = (c.lans[1].stateLog as Array).map(func(x): return String(x.state))
	print("  states, the host 30 frames late: the joiner %s" % str(cj))
	ok(_inOrder(cj, ["join_calling", "join_ready", "starting", "off"]) and c.lans[0].net.session != null, "states: the joiner calls until the host answers, then is ready and starts")
	_close(c)
	ticks = 600
	var q := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"goneAt": 100, "goneUntil": 400})
	var qh: Array = (q.lans[0].stateLog as Array).map(func(x): return String(x.state))
	print("  states, the friend quiet 5 s: the host %s" % str(qh))
	ok(_inOrder(qh, ["starting", "silent", "back"]) and not qh.has("gone") and q.lans[0].net.session.desync.is_empty(), "states: a friend quiet 5 s is silent at 3 s, then back, never gone, and the match agrees")
	_close(q)
	ticks = 700
	var g := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"goneAt": 100})
	var gh: Array = (g.lans[0].stateLog as Array).map(func(x): return String(x.state))
	print("  states, the friend gone: the host %s" % str(gh))
	ok(_inOrder(gh, ["starting", "silent", "gone"]), "states: a friend gone is silent at 3 s, then gone at 8 s")
	_close(g)
	ticks = 600
	var p := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, 200, 120, {})
	var ph: Array = (p.lans[0].stateLog as Array).map(func(x): return String(x.state))
	print("  states, the friend paused: the host %s" % str(ph))
	ok(ph.has("paused_by_friend"), "states: the friend's pause is paused_by_friend")
	_close(p)
	ticks = keepT
	for row in [["version", {"hs": "hello", "v": NetHandshake.PROTO + 1, "match": "k", "delay": 2, "got": false}], ["files", {"hs": "hello", "v": NetHandshake.PROTO, "match": "x", "delay": 2, "got": false}],
			["slow", {"hs": "hello", "v": NetHandshake.PROTO, "match": "k", "delay": 99, "got": false}]]:
		var hs := NetHandshake.new("k", NetDelay.device(1.0))
		var sink := NetLinkTransport.new(NetLoopback.Link.new(0.0, 0.0, 0.0, 1), NetLoopback.Link.new(0.0, 0.0, 0.0, 2), true)
		hs.take(0.0, row[1], sink)
		ok(hs.failReason == String(row[0]), "states: a hello refused for %s gives UI's card that reason (%s)" % [row[0], hs.failReason])
	for k in range(2):
		var st := Stand.new()
		st.S = null
		var nl := NetLan.new(st, {})
		nl.local = k
		nl.failed = "x"
		var ns: Dictionary = nl.netState(0.0)
		ok(String(ns.state) == "failed" and String(ns.get("reason", "")) == ("port" if k == 0 else "no_answer"), "states: a %s whose link didn't open is failed, %s (%s)" % ["host" if k == 0 else "joiner", "port" if k == 0 else "no_answer", str(ns)])
	print("  states: the warning, quiet, gone, paused and the failure reasons checked")


## Discovery on an in-memory home network for two seconds: a host at .20, a host on another network, a PC at .66 sending bad answers,
## and a joiner at .7. The joiner's list.
func _findOnBus() -> Array:
	var bus := NetDiscovery.Bus.new()
	var host := NetDiscovery.new(bus.join("192.168.1.20"), "192.168.1.20")
	host.hosting = true
	var far := NetDiscovery.new(bus.join("192.168.2.30"), "192.168.2.30")
	far.hosting = true
	var spoof: NetDiscovery.Link = bus.join("192.168.1.66")
	var joiner := NetDiscovery.new(bus.join("192.168.1.7"), "192.168.1.7")
	joiner.finding = true
	var P: int = NetHandshake.PROTO
	var c66: String = NetDiscovery.codeOf("192.168.1.66")
	var now: float = 0.0
	for f in range(120):
		now += 1000.0 / 60.0
		host.poll(now)
		far.poll(now)
		if f == 30:
			for pk in [{"d": "here", "v": P, "code": NetDiscovery.codeOf("192.168.1.20"), "state": "waiting"}, {"d": "here", "v": P, "state": "waiting"}, {"d": "here", "v": P, "code": "ZZZZ", "state": "waiting"},
					{"d": "here", "v": P - 1, "code": c66, "state": "waiting"}, {"d": "here", "v": P, "code": c66, "state": "full"}, {"d": "here", "v": P, "code": c66, "state": "waiting", "pad": "x".repeat(400)}]:
				spoof.send("192.168.1.7", pk)
		joiner.poll(now)
	return joiner.list(now)


## Step 4: the codes, discovery's rules, one friend, the code kept out of the LAN log, and join(code).
func _discoveryRows() -> void:
	var seen: Dictionary = {}
	var back: int = 0
	var typos: int = 0
	var refused: int = 0
	for o in range(1, 255):
		var c: String = NetDiscovery.codeOf("192.168.1.%d" % o)
		seen[c] = true
		if NetDiscovery.octetOf(c) == o:
			back += 1
		for i in range(NetDiscovery.CODE_LEN):
			for L in NetDiscovery.LETTERS:
				if L == c[i]:
					continue
				typos += 1
				if NetDiscovery.octetOf(c.left(i) + L + c.substr(i + 1)) < 0:
					refused += 1
	print("  codes: %d of 254 name their address, %d different; %d of %d one-letter mistakes refused" % [back, seen.size(), refused, typos])
	ok(back == 254 and seen.size() == 254, "codes: every home-network address 1 to 254 has its own code, which names it")
	ok(refused == typos, "codes: every one letter typed wrong is refused")
	ok(NetDiscovery.octetOf("") < 0 and NetDiscovery.octetOf("ACD") < 0 and NetDiscovery.octetOf("ACDEF") < 0 and NetDiscovery.octetOf("K7QM") < 0 and NetDiscovery.octetOf(1234) < 0
			and NetDiscovery.octetOf(NetDiscovery.codeOf("192.168.1.0")) < 0 and NetDiscovery.octetOf(NetDiscovery.codeOf("192.168.1.255")) < 0, "codes: other lengths, letters and kinds, and the network's own .0 and .255, are not codes")
	var l: Array = _findOnBus()
	print("  discovery: the joiner listed %d game(s)" % l.size())
	ok(l.size() == 1 and String(l[0].code) == NetDiscovery.codeOf("192.168.1.20") and String(l[0].state) == "waiting",
		"discovery: the joiner lists the host's game once, and nothing from another network, a code not its sender's, a malformed, oversized, other-protocol or full answer")
	var bus := NetDiscovery.Bus.new()
	var h := NetDiscovery.new(bus.join("192.168.1.20"), "192.168.1.20")
	h.hosting = true
	var j := NetDiscovery.new(bus.join("192.168.1.7"), "192.168.1.7")
	j.finding = true
	var now: float = 0.0
	var states: Array = []
	for f in range(600):
		now += 1000.0 / 60.0
		if f == 60:
			h.hosting = false
		h.poll(now)
		j.poll(now)
		var jl: Array = j.list(now)
		var s: String = "none" if jl.is_empty() else String(jl[0].state)
		if states.is_empty() or states[-1] != s:
			states.append(s)
	print("  discovery: a host that stops answering is listed %s" % str(states))
	ok(states == ["none", "waiting", "quiet", "none"] or states == ["waiting", "quiet", "none"], "discovery: a game no longer heard greys after 3 s and goes after 6 s")
	var dbus := NetDiscovery.Bus.new()
	var logPath: String = OS.get_user_data_dir().path_join("lan_check_disc.log")
	if FileAccess.file_exists(logPath):
		DirAccess.remove_absolute(logPath)
	var keepT: int = ticks
	ticks = 300
	var r := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"disc": dbus, "log": logPath})
	ticks = keepT
	var hd: NetDiscovery = r.lans[0].disc
	var firstWait: Array = (r.lans[0].stateLog as Array).filter(func(x): return String(x.state) == "host_waiting")
	var third := NetDiscovery.new(dbus.join("192.168.1.9"), "192.168.1.9")
	third.finding = true
	var t: float = 0.0
	for f in range(120):
		t += 1000.0 / 60.0
		third.poll(t)
		hd.poll(t)
	var logText: String = FileAccess.get_file_as_string(logPath) if FileAccess.file_exists(logPath) else ""
	var code20: String = NetDiscovery.codeOf("192.168.1.20")
	print("  discovery, the host's match: answering after its friend joined %s; a third PC listed %d; host_waiting with the code %s; the LAN log %d bytes, the code in it %s" % [hd.hosting, third.list(t).size(), not firstWait.is_empty() and String(firstWait[0].get("code", "")) == code20, logText.length(), logText.contains(code20)])
	ok(not hd.hosting and third.list(t).is_empty(), "discovery: one friend: once the friend is here the host answers no one else")
	ok(not firstWait.is_empty() and String(firstWait[0].get("code", "")) == code20, "discovery: host_waiting carries the host's code for its card")
	ok(logText.length() > 0 and not logText.contains(code20) and not logText.contains("192.168.1."), "discovery: the LAN log holds neither the code nor an address (Legal RL-338)")
	_close(r)
	var st := Stand.new()
	var nl := NetLan.new(st, {})
	nl.find("192.168.1.7", NetDiscovery.Bus.new().join("192.168.1.7"))
	var looking: String = String(nl.netState(0.0).state)
	var badCode: bool = nl.join("ZZZZ")
	var good: bool = nl.join(code20)
	var ns: Dictionary = nl.netState(0.0)
	ok(looking == "join_looking" and not badCode and good and String(nl.args.get("lan-join", "")) == "192.168.1.20" and nl.local == 1 and String(ns.state) == "join_calling" and String(ns.get("code", "")) == code20,
		"discovery: find() looks, join() refuses a non-code and calls a code's address, and join_calling carries the code")


## The Play again rows' end of a match, on every run of the tick that calls it, as that mode ends one. A one-on-one: a K.O. of fighter `who`. A Pile-On (every
## match is one on a tree whose data turns it on, as Orb's state does): the run's own end, which a K.O. never is: both players down (2) or the waves cleared (1).
static func _finish(S: SimState, who: int, over: int = 2) -> void:
	if S.hordeOn:
		if S.horde.over == 0:
			if over == 2:
				for s in range(SimHorde.seats):
					S.fighters[s].hd.phase = 7
			DirHorde._end(S, over)
	elif S.game.ko == null:
		SimDamage.ko(S, S.fighters[who], S.fighters[1 - who])


## A 1v1 to 600 ticks whose first match ends with a KO at tick 100 (a Pile-On, where the data makes it one: the run ends then, `over`). lost: the first PC sends no "again" (it presses at 160, the other at
## 200, so the other's next-round hello must start it); else the second PC presses at 160 and the first at 200. leave: [PC, frame].
func _rematchRun(lost: bool, leave: Array, over: int = 2) -> Dictionary:
	var keepT: int = ticks
	ticks = 600
	var again: Array = [160, 200] if lost else [200, 160]
	if leave[0] >= 0:
		again = [200, -1] if int(leave[0]) == 1 else [-1, 200]
	var firstSeed: int = NetLan.SEED
	var r: Dictionary = {}
	if lost:
		r = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"koAt": 100, "koOver": over, "again": again, "leave": leave, "quietAgain": true})
	else:
		r = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"koAt": 100, "koOver": over, "again": again, "leave": leave})
	ticks = keepT
	r["firstSeed"] = firstSeed
	return r


## Both PCs on the next match, the same new seed, its session started and agreeing.
func _rematched(r: Dictionary) -> bool:
	var a: NetLan = r.lans[0]
	var b: NetLan = r.lans[1]
	var sa: NetSession = a.net.session
	var sb: NetSession = b.net.session
	return a.rematches == 1 and b.rematches == 1 and a.seed == b.seed and a.seed != int(r.firstSeed) and sa != null and sb != null and sa.desync.is_empty() and sb.desync.is_empty() and sa.checksMatched > 0 and sb.checksMatched > 0 and a.net.hs.failed == "" and b.net.hs.failed == ""


## A rematch as _rematchRun's, a one-on-one's, where each PC presses with its own choice: [[the host's pick, ground], [the friend's]]. quiet: the PC whose "again" is never sent (0 or 1,
## -1 neither), so the other hears its choice from its next hello only. extra: more of _run's options. r.first is the first match's world, both PCs'.
func _choiceRun(choices: Array, quiet: int = -1, extra: Dictionary = {}) -> Dictionary:
	var keepT: int = ticks
	ticks = 600
	var first: Array = [[{}, {}]]
	var opts: Dictionary = {"koAt": 100, "koOver": 2, "again": [160, 200] if quiet == 0 else [200, 160], "choices": choices,
		"at": {1: func(lans, _p) -> void:
			first[0] = [(lans[0].net.hs.world as Dictionary).duplicate(), (lans[1].net.hs.world as Dictionary).duplicate()]
			if quiet >= 0:
				lans[quiet].sendAgain = false}}
	opts.merge(extra, true)
	var r: Dictionary = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, opts)
	ticks = keepT
	r["first"] = first[0]
	return r


## The next match both PCs are on: [the same seed as the first, the two seeds agree, the two fighters each PC plays it with, the swap each says, its ground and towns as the first match's, it agrees].
func _next(r: Dictionary, firstSeed: int = NetLan.SEED) -> Dictionary:
	var a: NetLan = r.lans[0]
	var b: NetLan = r.lans[1]
	var sa: NetSession = a.net.session
	var sb: NetSession = b.net.session
	var run: bool = a.rematches == 1 and b.rematches == 1 and sa != null and sb != null
	var who: Array = []
	for l in [a, b]:
		who.append([String(l.gameHost.S.fighters[0].id), String(l.gameHost.S.fighters[1].id)])
	var ground: bool = run
	for k in range(2):
		var w: Dictionary = r.lans[k].net.hs.world
		ground = ground and not (r.first[k] as Dictionary).is_empty() and w.get("g") == r.first[k].get("g") and w.get("t") == r.first[k].get("t") and w.get("n") == r.first[k].get("n")
	return {"same": a.seed == firstSeed, "one": a.seed == b.seed, "who": who, "swapped": [a.swapped, b.swapped], "ground": ground,
		"agrees": run and a.seed == b.seed and sa.desync.is_empty() and sb.desync.is_empty() and sa.checksMatched > 0 and sb.checksMatched > 0 and a.fighters() == b.fighters()}


## Each PC's player's automatic helps (a Simple layout's auto burst and auto special), from their own PC whatever the host's set-up said for the two seats.
func _helpRows() -> void:
	var simple: Array = ["autoBurst", "specialAuto"]
	var held: Dictionary = {"v2": [true, true], "assists": [["autoBurst"], []], "intro": false, "horde": false}   # the host PC's idea of both seats
	var offered: Dictionary = {"seed": 4242, "setup": held}
	var keepT: int = ticks
	ticks = 600
	var r := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"offer": offered, "assists": [[], simple]})
	ok(_helps(r, [[], simple]), "helps: the joiner's own are on their fighter on both PCs, and the host's are the host's own, whatever the offer said")
	_close(r)
	r = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"offer": offered, "assists": [null, simple]})
	ok(_helps(r, [["autoBurst"], []]), "helps: with one PC saying none, both leave the set-up as it was")
	_close(r)
	var q := _choiceRun([["", ""], ["", ""]], -1, {"assists": [["specialAuto"], simple]})
	ok(q.lans[0].rematches == 1 and q.lans[1].rematches == 1 and _helps(q, [["specialAuto"], simple]), "helps: and after Play again")
	_close(q)
	ticks = keepT


## A beam answered by a beam, over the link, both with the right stick (the signature is the stick's beam): the host holds its beam to the top
## and lets go, the joiner fires back in the window, and in the struggle the joiner presses X on each beat. With the joiner saying it pushes
## with the buttons those presses count, on both PCs; the control, with nothing said, reads the stick, and they move nothing.
class Struggler extends Player:
	var lan: NetLan
	var second: bool = false     # the joiner: it fires back, then presses X
	var fireAt: int = 30         # the host: the tick it starts holding its beam
	var hold: int = 0            # ... and how long it holds it
	var answeredAt: int = -1     # the joiner: the tick its fire-back went
	var lowest: float = 2.0      # the struggle's point as this PC last saw it, at its lowest: toward the second fighter
	var start: float = -1.0      # ... and where it began
	var way: String = ""         # how the director reads the second fighter's push here

	func intent() -> SimIntent:
		var i := SimIntent.new()
		if lan.net == null or lan.net.session == null:
			return i
		var S: SimState = lan.gameHost.S
		var f: int = lan.net.session.frame
		var A = S.fighters[0]
		var D = S.fighters[1]
		if not second:
			if f == fireAt:
				hold = int((DirBeamMove.cfg().stageTicks as Array)[DirBeamMove.stageCount(A) - 1]) + 2
			var held: int = f - fireAt
			if hold > 0 and held >= 0 and held <= hold:
				i.rsStart = held == 0
				i.rsHeld = held < hold
				i.rsRelease = held == hold
				i.rsAim = DirBeamSpace.sectorTo(S, A, D)
				_toward(i, A, D)
		elif DirBeamSpace.on():   # a beam in space opens no window: a player answers by firing one back
			var back: int = f - (fireAt + 3)
			var need: int = int((DirBeamMove.cfg().stageTicks as Array)[DirBeamMove.stageCount(D) - 1]) + 2
			if back >= 0 and back <= need:
				i.rsStart = back == 0
				i.rsHeld = back < need
				i.rsRelease = back == need
				i.rsAim = DirBeamSpace.sectorTo(S, D, A)
				_toward(i, D, A)
		elif answeredAt == f or (answeredAt < 0 and DirBeamPlay.windowOpen(S, D)):
			answeredAt = f
			i.rsStart = true
			i.rsHeld = true
			_toward(i, D, A)
		if S.game.clash != null:
			if start < 0.0:
				start = float(S.game.clash.mid)
			lowest = minf(lowest, float(S.game.clash.mid))
			way = DirBeam.pushModeOf(S, D)
			var rb = DirBeam._struggleBeat(S.dirS.ex) if second else null
			if rb != null:
				# the beat as the tick that reads this press will count it
				var rel: int = int(round((S.dirS.ex.t - float(rb.args.bs.t0)) * DirData.TICKS_PER_SEC)) + 1 + lan.net.session.delay
				var past: int = rel % int(DirBeam._bs().pulseTicks)
				i.light = past == 0
				i.lightHeld = past < 3
		return i

	func _toward(i: SimIntent, from, to) -> void:
		i.rsMask = DirStick.RB
		i.stanceMask = DirStick.RB
		i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(from.x, to.x) >= 0.0 else SimStrikeRead.LEFT


func _struggleRow() -> void:
	var keepT: int = ticks
	ticks = 420
	var duel: Dictionary = {"seed": 4242, "setup": {"v2": [true, true], "assists": [[], []], "intro": false, "horde": false}}
	for said in [["stick", "face"], [null, null]]:
		var r := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"offer": duel, "push": said, "struggle": 30})
		var with: bool = said[1] == "face"
		var good: bool = true
		for k in range(2):
			var l: NetLan = r.lans[k]
			var s: NetSession = l.net.session
			var p: Struggler = r.players[k]
			var moved: bool = p.start >= 0.0 and p.lowest < p.start - 0.01
			good = good and s != null and s.desync.is_empty() and s.checksMatched > 0 and p.start >= 0.0 and p.way == ("face" if with else "stick") and moved == with
			good = good and JSON.stringify(l.gameHost.setup_used.get("pushMode")) == (JSON.stringify(said) if with else "null")
			print("  struggle, %s, PC %d: read as %s, the point from %.3f to %.3f at its lowest, set-up %s, checks %d" % ["buttons said" if with else "control", k, p.way, p.start, p.lowest, str(l.gameHost.setup_used.get("pushMode")), s.checksMatched if s != null else -1])
		ok(good, "struggle: no stage: no struggle began" if r.players[0].start < 0.0 and r.players[1].start < 0.0 else ("struggle: a joiner who pushes with the buttons can push, on both PCs" if with else "struggle, the control: with nothing said, the buttons move nothing"))
		_close(r)
	ticks = keepT


## Both PCs play, and check out, with want[slot]'s helps on each fighter and in the set-up their saved files hold.
func _helps(r: Dictionary, want: Array) -> bool:
	var good: bool = true
	for k in range(2):
		var l: NetLan = r.lans[k]
		var s: NetSession = l.net.session
		good = good and s != null and s.desync.is_empty() and s.checksMatched > 0 and JSON.stringify(l.gameHost.setup_used.get("assists")) == JSON.stringify(want)
		for slot in range(2):
			var bits: int = 0
			for name in want[slot]:
				bits |= 1 << SimAct.ASSISTS.find(name)
			good = good and l.gameHost.S.fighters[slot].act.assist == bits
		if not good:
			print("  helps, PC %d: set-up %s, fighters %d and %d, checks %d" % [k, str(l.gameHost.setup_used.get("assists")), l.gameHost.S.fighters[0].act.assist, l.gameHost.S.fighters[1].act.assist, s.checksMatched if s != null else -1])
	return good


## Play again with a fighter pick and the same start (Orb, 26 December; docs/design/the-rematch.md).
func _freshRows() -> void:
	var pa: String = "PROTAGONIST"
	var rv: String = "RIVAL"
	ok(NetLan.pickable() == [pa, rv] and UiModes.fighters() == NetLan.pickable(), "fresh: the two the roster lets a player take, as UI's list has them (%s)" % str(NetLan.pickable()))
	var bad: Array = []
	for c in [[["", ""], [pa, rv], false], [["", pa], [rv, pa], true], [[rv, ""], [rv, pa], true], [[rv, pa], [rv, pa], false], [[pa, ""], [pa, rv], false], [["REFERENCE", "NOBODY"], [pa, rv], false], [[rv, rv], [rv, pa], true], [[pa, pa], [rv, pa], true]]:
		var got: Dictionary = NetLan.pairOf([pa, rv], c[0][0], c[0][1], NetLan.pickable(), false)
		if got.slots != c[1] or got.swapped != c[2]:
			bad.append([c[0], got])
	ok(bad.is_empty() and NetLan.pairOf([pa, rv], "", pa, NetLan.pickable(), true) == {"slots": [pa, pa], "swapped": false},
		"fresh: one pick of the other's fighter swaps the two and says so, an exchange both asked for says nothing, a pick the roster hasn't got keeps, and two may share one where the game allows it (%s)" % str(bad))
	ok(NetLan.savedDirFor("macOS", "/A.app/Contents/MacOS", "/data") == "/data/saved" and NetLan.savedDirFor("Windows", "C:/g", "C:/u") == "C:/g/saved" and NetLan.savedDirFor("Linux", "/g", "/u") == "/g/saved",
		"saved: beside the game on Windows and Linux, in the game's own data folder on a Mac")
	var plain := _choiceRun([["", ""], ["", ""]])
	var n0: Dictionary = _next(plain)
	ok(not n0.same and n0.agrees and n0.who == [[pa, rv], [pa, rv]] and n0.swapped == [false, false] and plain.lans[0].net.hs.choice.is_empty() and plain.lans[1].net.hs.choice.is_empty(),
		"fresh: a plain Play again is as it was: a new seed, the same fighters, and nothing more said (%s)" % str(n0))
	_close(plain)
	for row in [
			["the host's same start, the friend's choice of it not needed", [["", "fresh"], ["", ""]], -1, true, [pa, rv], false],
			["only the friend asks for the same start: the host's word counts", [["", ""], ["", "fresh"]], -1, false, [pa, rv], false],
			["the friend takes the host's fighter: swapped", [["", "fresh"], [pa, ""]], -1, true, [rv, pa], true],
			["the host takes the friend's, its again lost: the friend hears it from the hello", [[rv, "fresh"], ["", ""]], 0, true, [rv, pa], true],
			["the friend takes the host's, their again lost: the host hears it from the hello", [["", "fresh"], [pa, ""]], 1, true, [rv, pa], true],
			["both ask for each other's: exchanged, with nothing to say", [[rv, "kept"], [pa, ""]], -1, true, [rv, pa], false],
			["picks the roster hasn't got are not taken", [["REFERENCE", "fresh"], ["NOBODY", "nonsense"]], -1, true, [pa, rv], false]]:
		var r := _choiceRun(row[1], row[2])
		var n: Dictionary = _next(r)
		print("  fresh, %s: %s" % [row[0], str(n)])
		ok(n.agrees and n.same == row[3] and (not row[3] or n.ground) and n.who == [row[4], row[4]] and n.swapped == [row[5], row[5]], "fresh, %s (%s)" % [row[0], str(n)])
		_close(r)
	_cardRows()
	var host: Dictionary = {"v2": [true, true], "assists": [[], []], "intro": false, "horde": true}   # a Pile-On: the players are its first two
	var po := _choiceRun([["", "fresh"], [pa, ""]], -1, {"offer": {"seed": 4242, "setup": host}})
	var np: Dictionary = _next(po, 4242)
	ok(np.agrees and np.same and np.ground and np.who == [[rv, pa], [rv, pa]] and np.swapped == [true, true] and po.lans[0].gameHost.S.hordeOn,
		"fresh, a Pile-On: the same start with the two swapped, on both, and they agree (%s)" % str(np))
	_close(po)


## The match-over card before anyone has pressed: each PC's choice on the other's screen; then the presses, a changed mind, and a late card that must not undo a press.
func _cardRows() -> void:
	var pa: String = "PROTAGONIST"
	var rv: String = "RIVAL"
	var seen: Array = [{}, {}]
	var r := _choiceRun([["", ""], ["", ""]], -1, {"again": [260, 240], "at": {
		1: func(lans, _p) -> void: seen[1] = [(lans[0].net.hs.world as Dictionary).duplicate(), (lans[1].net.hs.world as Dictionary).duplicate()],
		150: func(lans, _p) -> void:
			lans[1].set_fighter(pa)
			lans[0].set_ground("fresh"),
		200: func(lans, _p) -> void: seen[0] = {"friend": [lans[0].friendFighter(), lans[1].friendFighter()], "ground": [lans[0].ground(), lans[1].ground()], "ready": [lans[0].friendReady(), lans[1].friendReady()], "rematches": lans[0].rematches}}})
	r.first = seen[1]
	var n: Dictionary = _next(r)
	var told: Array = (r.lans[0].stateLog as Array).filter(func(x) -> bool: return x.get("friend") == pa)
	var heard: Array = (r.lans[1].stateLog as Array).filter(func(x) -> bool: return x.get("ground") == "fresh")
	var both: Array = []
	for k in range(2):
		both.append((r.lans[k].stateLog as Array).any(func(x) -> bool: return x.state == "starting" and x.get("swapped") == true))
	print("  the card before the press: %s; then %s" % [str(seen[0]), str(n)])
	ok(seen[0].friend == [pa, pa] and seen[0].ground == ["fresh", "fresh"] and seen[0].ready == [false, false] and seen[0].rematches == 0 and not told.is_empty() and not heard.is_empty(),
		"card: before anyone presses, the host sees the friend's pick and the friend the host's ground, both on the states UI is given (%s, %d and %d states)" % [str(seen[0]), told.size(), heard.size()])
	ok(n.agrees and n.same and n.ground and n.who == [[rv, pa], [rv, pa]] and both == [true, true] and r.lans[0].nextPick == "" and r.lans[1].nextPick == "" and r.lans[0].ground() == "new" and r.lans[1].ground() == "new",
		"card: both then press: the next match has what the cards held, both are told they swapped as it starts, and the next card starts clean (%s %s)" % [str(n), str(both)])
	_close(r)
	var mid: Array = [{}, {}]
	var q := _choiceRun([["", ""], ["", ""]], -1, {"again": [240, 200], "at": {
		150: func(lans, _p) -> void: lans[1].set_fighter(pa),
		180: func(lans, _p) -> void: lans[1].set_fighter(rv),
		205: func(lans, _p) -> void: lans[1].net.tr.send(0.0, {"hs": "card", "n": 0, "k": 999999, "pick": pa, "ground": ""}),
		225: func(lans, _p) -> void: mid[0] = {"friend": lans[0].friendFighter(), "ready": [lans[0].friendReady(), lans[1].friendReady()], "late": lans[0].net.hs.theirCard.get("pick")}}})
	var m: Dictionary = _next(q)
	print("  a changed mind and a late card: %s; then %s" % [str(mid[0]), str(m.who)])
	ok(mid[0].late == pa and mid[0].friend == rv and mid[0].ready == [true, false] and m.who == [[pa, rv], [pa, rv]] and m.swapped == [false, false] and m.agrees,
		"card: the friend's press is their last word: a card telling that arrives after it changes nothing, and the host reads them as ready (%s %s)" % [str(mid[0]), str(m)])
	_close(q)


## Step 5: Play again, a lost again, a leave after the match and a leave in it.
func _rematchRows() -> void:
	var r: Dictionary = _rematchRun(false, [-1, -1], 1)   # in a Pile-On, after the waves are cleared; the rows below, after both are down
	print("  Play again rows: %s" % ("Pile-Ons, ended as a run ends" if r.lans[0].gameHost.S.hordeOn else "one-on-ones, ended by K.O."))
	var s0: Array = (r.lans[0].stateLog as Array).map(func(x): return String(x.state))
	var s1: Array = (r.lans[1].stateLog as Array).map(func(x): return String(x.state))
	print("  rematch: rematches %d and %d, seeds the same %s, checkpoints of the new match %d; states, the first PC %s; the second %s" % [r.lans[0].rematches, r.lans[1].rematches, r.lans[0].seed == r.lans[1].seed, r.lans[0].net.session.checksMatched if r.lans[0].net.session != null else -1, str(s0), str(s1)])
	ok(_rematched(r), "rematch: both pressed Play again, and the next match started on both PCs with a new seed and agrees")
	ok(_inOrder(s0, ["friend_wants_rematch", "starting"]) and _inOrder(s1, ["over_waiting", "starting"]), "rematch: the PC that presses first waits (over_waiting), the other's card says its friend wants to play again, then the next match starts on both")
	_close(r)
	var q: Dictionary = _rematchRun(true, [-1, -1])
	print("  rematch, the first PC's again lost: rematches %d and %d, agreed %s" % [q.lans[0].rematches, q.lans[1].rematches, _rematched(q)])
	ok(_rematched(q), "rematch: with one PC's again lost, the other's next-round hello starts it, and the next match agrees")
	_close(q)
	var g: Dictionary = _rematchRun(false, [1, 180])
	var g0: Array = (g.lans[0].stateLog as Array).map(func(x): return String(x.state))
	print("  leave after the match: the first PC %s, rematches %d" % [str(g0), g.lans[0].rematches])
	ok(g0.has("friend_left") and g.lans[0].rematches == 0, "leave: a friend who goes back to the menu after the match shows friend_left, and Play again alone starts nothing")
	_close(g)
	var keepT: int = ticks
	ticks = 600
	var m: Dictionary = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"leave": [1, 200]})
	ticks = keepT
	var m0: Array = (m.lans[0].stateLog as Array).map(func(x): return String(x.state))
	print("  leave in the match: the first PC %s, the computer from tick %d, frame %d" % [str(m0), m.lans[0].droppedAt, m.lans[0].net.session.frame])
	ok(m0.has("gone") and not m0.has("friend_left") and m.lans[0].droppedAt >= 0 and m.lans[0].net.session.frame > 500, "leave: a friend who leaves mid-match shows gone, the computer takes their side at once, and the match goes on")
	_close(m)


const AGAIN_CALLS: int = 30    # the built-over-frames rows: frames the joiner calls before the host runs one, so its 15 s have started, as over a real link
const AGAIN_PRESS: int = 1020  # ... the first Play again, past those 15 s; the other PC's AGAIN_GAP frames after it
const AGAIN_GAP: int = 30
const AGAIN_CARD: int = 300    # ... from here the match-over card holds both games until their next match


## Play again with each PC's next match built over frames (NetLan.adoptFn and buildingFn, as NetLanLink gives them), the joiner adopting the host's offer and giving up
## after NetLanLink.GIVE_UP_MS. The first match ends at tick 60. build: the next match's frames on [the host, the joiner]. first: who presses first. lose: whose
## "again" is lost, once (-1: none). oneStep: the host runs no frame while it builds (a planet's last load step). dies: the host runs no frame after the second press.
## over: frames to run after the second press.
func _againRun(build: Array, first: int, lose: int = -1, oneStep: bool = false, dies: bool = false, over: int = 0) -> Dictionary:
	var prof: Dictionary = NetLoopback.PROFILES["lan"]
	var ab := NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 21)
	var ba := NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 23)
	var setup: Dictionary = {"v2": [true, true], "assists": [[], []], "intro": false, "horde": false}
	var clockMs: Array = [0.0]
	var at: Array = [0]           # the frame now
	var lans: Array = []
	var links: Array = []
	var job: Array = [[], []]     # the build asked for: [seed, ai, setup]
	var left: Array = [0, 0]
	var built: Array = [0, 0]     # frames each PC spent building its next match
	var began: Array = [-1, -1]   # ... and the frames after the second press at which it began
	var second: int = AGAIN_PRESS + AGAIN_GAP
	for k in range(2):
		var st := Stand.new()
		st.S = SimCore.createSim()
		SimCore.newMatch(st.S, NetLan.SEED, NetLan.AI, setup)
		st.setup_used = setup.duplicate(true)
		var l := NetLan.new(st, {})
		l.sayTitle = false
		l.clock = func() -> float: return clockMs[0]
		l.local = k
		l.seed = NetLan.SEED
		var link := Lossy.new(ab if k == 0 else ba, ba if k == 0 else ab, true)
		links.append(link)
		l.net = NetHost.new(link, st.S, k, NetHandshake.keyOf(NetLan.SEED, NetLan.AI, st.setup_used), NetDelay.device(1.0), l.pad)
		l.adoptOffers = k == 1
		l.joinGiveUpMs = NetLanLink.GIVE_UP_MS if k == 1 else 0.0
		l.shareMatch(k == 0)
		var kk: int = k
		l.adoptFn = func(sd: int, ai: Dictionary, su: Dictionary) -> void:
			job[kk] = [sd, ai.duplicate(true), su.duplicate(true)]
			left[kk] = int(build[kk])
			began[kk] = at[0] - second
		l.buildingFn = func() -> bool: return left[kk] > 0
		var lw: WeakRef = weakref(l)   # (a session whose own hook holds its NetLan is never freed)
		l.net.configure = func(sess: NetSession) -> void:
			var me: NetLan = lw.get_ref()
			me.setUp(sess)
			var firstMatch: bool = me.rematches == 0
			sess.beforeTick = func(S: SimState, t: int) -> void:
				if t == 60 and firstMatch:
					_finish(S, 1)
		lans.append(l)
	var delays: Array = [-1, -1]   # the input wait of the first match and, at the end, of the next
	var ended: bool = false
	var total: int = second + (over if over > 0 else maxi(int(build[0]), int(build[1])) + 420)
	var waiting100: bool = false
	for frame in range(total):
		at[0] = frame
		clockMs[0] += 1000.0 / 60.0
		if frame == AGAIN_PRESS:
			ended = lans.all(func(l): return SimCore.ended(l.gameHost.S))
			delays[0] = maxi(lans[0].net.session.delay, lans[1].net.session.delay) if lans[0].net.session != null and lans[1].net.session != null else -1
			if lose >= 0:
				links[lose].loseAgain = 1
			lans[first].play_again()
		if frame == second:
			lans[1 - first].play_again()
		for k in range(2):
			if k == 0 and (frame < AGAIN_CALLS or (dies and frame > second)):
				continue
			var l: NetLan = lans[k]
			var stuck: bool = k == 0 and oneStep and int(left[0]) > 0
			if not stuck:
				l.poll(clockMs[0])
			if int(left[k]) > 0:
				left[k] = int(left[k]) - 1
				built[k] = int(built[k]) + 1
				if int(left[k]) == 0:
					SimCore.newMatch(l.gameHost.S, int(job[k][0]), job[k][1], job[k][2])
					l.gameHost.setup_used = (job[k][2] as Dictionary).duplicate(true)
			if stuck:
				continue
			if frame < AGAIN_CARD or l.rematches > 0:
				l.tick(SimIntent.new())
			else:
				l.idle()
			l.gameHost.S.out.feed.clear()
			l.gameHost.S.out.fx.clear()
		if frame == second + 6000:
			waiting100 = String(lans[1].netState(clockMs[0]).state) == "join_calling"
	var s1: Array = (lans[1].stateLog as Array).map(func(x): return String(x.state))
	if lans[0].net.session != null and lans[1].net.session != null:
		delays[1] = maxi(lans[0].net.session.delay, lans[1].net.session.delay)
	return {"lans": lans, "built": built, "began": began, "lost": links[0].lost + links[1].lost, "delays": delays, "ended": ended, "failed": s1.has("failed"), "states": s1, "waiting100": waiting100}


## How often a PC's UI heard "starting": once a match.
func _starts(l: NetLan) -> int:
	return (l.stateLog as Array).filter(func(x): return String(x.state) == "starting").size()


## Both PCs in the next match of an _againRun, built once on each over the frames asked, on one new seed, and agreeing.
func _againStarted(r: Dictionary, build: Array) -> bool:
	var a: NetLan = r.lans[0]
	var b: NetLan = r.lans[1]
	var sa: NetSession = a.net.session
	var sb: NetSession = b.net.session
	return bool(r.ended) and int(r.built[0]) == int(build[0]) and int(r.built[1]) == int(build[1]) and a.rematches == 1 and b.rematches == 1 and a.seed == b.seed and a.seed != NetLan.SEED \
		and _starts(a) == 2 and _starts(b) == 2 and sa != null and sb != null and sa.desync.is_empty() and sb.desync.is_empty() and sa.checksMatched > 0 and sb.checksMatched > 0 and a.net.hs.failed == "" and b.net.hs.failed == ""


func _againRows() -> void:
	for row in [
		["the joiner presses first, the host's next match 1.5 s longer to build, in one step", [150, 60], 1, -1, true],
		["the joiner presses first, the host's 19 s longer, in one step", [1200, 60], 1, -1, true],
		["the joiner presses first, the host's 19 s longer, over frames", [1200, 60], 1, -1, false],
		["the joiner presses first, its own 1.5 s longer", [60, 150], 1, -1, false],
		["the joiner presses first, the host's one again lost, the host's build 19 s longer", [1200, 60], 1, 0, false],
		["the host presses first, the joiner's one again lost", [60, 60], 0, 1, false],
	]:
		var lose: int = row[3]
		var r: Dictionary = _againRun(row[1], int(row[2]), lose, bool(row[4]))
		var other: int = int(row[2])   # the PC whose again was lost pressed second: the other one must not wait for its build to end
		var promptly: bool = lose < 0 or (int(r.lost) == 1 and int(r.began[other]) >= 0 and int(r.began[other]) <= 60)
		var good: bool = _againStarted(r, row[1]) and not bool(r.failed) and int(r.delays[0]) > 0 and int(r.delays[1]) == int(r.delays[0]) and promptly
		print("  Play again, %s: rematches %d and %d, built %s frames, the builds began %s frames after the second press, %d again lost, input wait %d then %d, \"starting\" heard %d and %d times, the joiner's card failed %s" % [
			row[0], r.lans[0].rematches, r.lans[1].rematches, str(r.built), str(r.began), int(r.lost), int(r.delays[0]), int(r.delays[1]), _starts(r.lans[0]), _starts(r.lans[1]), str(r.failed)])
		ok(good, "Play again, %s: both start the next match and agree, at the first match's input wait%s" % [row[0], ", and neither waits for the other's build" if lose >= 0 else ""])
		_close(r)
	var d: Dictionary = _againRun([100000, 60], 1, -1, true, true, 7500)
	print("  Play again, the host dies after its press: the joiner built %s frames, calling at 100 s %s, its states %s" % [str(d.built[1]), str(d.waiting100), str(d.states.slice(-3))])
	ok(int(d.built[1]) == 60 and bool(d.waiting100) and bool(d.failed) and String(d.states.back()) == "failed", "Play again, the host dies after its press: the joiner still calls at 100 s and says no answer by 125 s")
	_close(d)


## Play again on a guess. The PC `late` runs no frame and sends nothing from frame 150 to 199. The other, `early`, runs on without its inputs, and its match ends at
## a tick where the late PC's player is KO'd unless he has turned by then: he hadn't, as far as it knows. At frame 170 its player presses Play again. At 200 the late
## PC is back, its player turned or not. turned: the end was wrong, the match goes on and ends for good at tick 260; else it stood. The late PC's player presses
## Play again at 430, the early PC's at 470 (turned: his press at 170 doesn't count). r.seen holds what both PCs were at each look, [the first PC's, the second's].
func _takenBackRun(late: int, turned: bool) -> Dictionary:
	var early: int = 1 - late
	var guess: Array = [-1, late]
	var seen: Dictionary = {}
	var look: Callable = func(name: String, lans: Array) -> void:
		seen[name] = {
			"ended": lans.map(func(l): return SimCore.ended(l.gameHost.S)),
			"want": lans.map(func(l): return l.wantAgain),
			"heard": lans.map(func(l): return l.net.hs.theirAgain),
			"state": lans.map(func(l): return String(l.netState(-1.0).state)),
			"rematches": lans.map(func(l): return l.rematches),
			"overs": lans.map(func(l): return (l.saves as Array).filter(func(f): return String(f).contains("-over")).size()),
		}
	var at: Dictionary = {}
	at[150] = func(lans: Array, _players: Array) -> void:
		guess[0] = lans[late].net.session.frame + lans[late].net.session.delay + 2   # past every input the late PC has sent, and a tick neither has run
	at[170] = func(lans: Array, _players: Array) -> void:
		lans[early].play_again()
	at[200] = func(lans: Array, players: Array) -> void:
		look.call("guess", lans)
		players[late].turned = turned
	at[240] = func(lans: Array, _players: Array) -> void:
		look.call("back", lans)
	at[430] = func(lans: Array, _players: Array) -> void:
		look.call("end", lans)
		lans[late].play_again()
	at[460] = func(lans: Array, _players: Array) -> void:
		look.call("one", lans)
	if turned:
		at[470] = func(lans: Array, _players: Array) -> void:
			lans[early].play_again()
	var keepT: int = ticks
	ticks = 800
	var r: Dictionary = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"at": at, "guess": guess, "goneAt": 150, "goneUntil": 200, "gonePc": late, "koAt": 260 if turned else -1,
		"saveDir": OS.get_user_data_dir().path_join("lan_check_again")})
	ticks = keepT
	r["firstSeed"] = NetLan.SEED
	r["seen"] = seen
	return r


## Play again on an end that is taken back, on either PC, and on one that stands (_takenBackRun).
func _takenBackRows() -> void:
	for late in [1, 0]:
		var early: int = 1 - int(late)
		var name: String = "the first PC" if early == 0 else "the second PC"
		var r: Dictionary = _takenBackRun(int(late), true)
		var s: Dictionary = r.seen
		var st: Array = (r.lans[early].stateLog as Array).map(func(x): return String(x.state))
		print("  Play again on an end taken back, %s: the guess %s, back %s, the end %s, one press %s; its states %s; at the end rematches %d and %d" % [name, str(s.guess), str(s.back), str(s.end), str(s.one), str(st), r.lans[0].rematches, r.lans[1].rematches])
		ok(s.guess.ended[early] and not s.guess.ended[late] and s.guess.want[early] and s.back.ended == [false, false] and s.end.ended == [true, true], "Play again taken back, %s: staged (its match ended on a guess, its player pressed, the late inputs undid the end, and the match ended for good later)" % name)
		ok(s.back.want == [false, false] and int(s.back.heard[late]) < 0 and s.end.state == ["off", "off"], "Play again taken back, %s: the press goes with the end, and the other PC never heard of it" % name)
		ok(s.one.rematches == [0, 0] and s.one.state[early] == "friend_wants_rematch" and s.one.state[late] == "over_waiting", "Play again taken back, %s: at the real end the friend's Play again alone starts nothing, and this PC's card says the friend wants to" % name)
		ok(_inOrder(st, ["over_waiting", "off", "friend_wants_rematch", "starting"]) and _rematched(r), "Play again taken back, %s: UI is told (waiting, then off), and both presses on the real end start the next match, which agrees" % name)
		ok(int(s.back.overs[early]) == 0 and int(s.one.overs[early]) == 1, "Play again taken back, %s: the guess isn't saved as the match's end, and the real end is, once" % name)
		_close(r)
	var k: Dictionary = _takenBackRun(1, false)
	var ks: Dictionary = k.seen
	print("  Play again on an end that stands: the guess %s, back %s, one press %s" % [str(ks.guess), str(ks.back), str(ks.one)])
	ok(ks.guess.ended == [true, false] and ks.back.ended == [true, true] and ks.back.want[0] and int(ks.back.heard[1]) == 0 and ks.back.rematches == [0, 0], "Play again on an end that stands: pressed while it was still a guess, it's kept, and sent once the end is sure")
	ok(ks.one.rematches == [1, 1] and _rematched(k), "Play again on an end that stands: the friend's press then starts the next match, which agrees")
	_close(k)


var _w0: SimState = null   # the first PC's world for the world rows, built once (_worldPair)


## The build in the hello: two commits are refused on both PCs on the version card; the same commit, or a PC with no stamp, plays.
## The host's pick (cfg "net_mode"; main.gd names "horde" by it): a match against each other, joined from a host over the pretend link. The joiner's card says which
## match it is before they accept, both play it, each throws the other once, and Play again starts another one-on-one.
const DUEL: Dictionary = {"seed": 4242, "setup": {"v2": [true, true], "assists": [[], []], "intro": false, "horde": false, "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"}}
## [the stick goes across, let go, which way, who throws]. Both ticks of each stay clear of _run's own hit-stops (every 97th tick from 50, twelve long): NetLan holds a one-tick
## press back while the match is frozen (the pad holds it for the player; this check's thrower presses once), so one sent into a freeze never goes.
const DUEL_THROWS: Array = [[260, 330, 1.0, 0], [600, 680, -1.0, 1]]


## Dry ground on the offer's planet, no house near and no steeper than 16 degrees for 768 units each way.
func _duelFlat() -> float:
	var S := SimCore.createSim()
	SimCore.newMatch(S, int(DUEL.seed), NetLan.AI, DUEL.setup.duplicate(true))
	var at: float = -1.0
	var steep: float = tan(deg_to_rad(16.0)) * 256.0
	for i in range(int(SimConst.W / 160.0)):
		var x: float = SimWrap.wrap(float(i) * 160.0)
		var good: bool = WorldStructures.along(S, SimWrap.wrap(x - 600.0), SimWrap.wrap(x + 600.0), 10.0).is_empty()
		for k in range(-24, 25):
			if not good:
				break
			var xk: float = SimWrap.wrap(x + 32.0 * float(k))
			var g: float = WorldTerrain.groundY(S, xk)
			good = not WorldTerrain.seaAt(S, xk) and WorldWater.surfaceAt(S, xk) <= g + 1.0 and absf(g - WorldTerrain.groundY(S, SimWrap.wrap(xk - 256.0))) <= steep
		if good:
			at = x
			break
	SimCore.dispose(S)
	return at


func _duelRows() -> void:
	var keepT: int = ticks
	var keepThrow: int = DirStick.throwForce
	DirStick.throwForce = 1   # the throw on, whatever the data says: these rows are about playing it over the link
	var x: float = _duelFlat()
	ok(x >= 0.0, "duel: level ground for the throws")
	for pname in ["lan", "p120"]:
		_duelRun(pname, x)
	var other: Dictionary = DUEL.duplicate(true)
	other.setup["horde"] = true
	var card: Array = [{}]
	ticks = 200
	var see := func(lans, _p) -> void:
		card[0] = lans[1].netState(lans[1].clock.call())
	var r := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"offer": other, "warnUntil": 150, "at": {149: see}})
	ok(card[0].get("state") == "join_warning" and card[0].match.get("mode") == "pile_on", "duel: the same card of a Pile-On says pile_on (said %s)" % str(card[0].get("match", {}).get("mode")))
	_close(r)
	var duel: Dictionary = NetLan.picked({"horde": true, "waves": 4, "pace": "fast"}, {"net_mode": "duel"})
	var kept: Dictionary = NetLan.picked({"horde": true, "waves": 4, "pace": "fast"}, {})
	ok(duel == {"horde": false} and kept == {"horde": true, "waves": 4, "pace": "fast"} and NetLan.picked({"horde": true}, {"net_mode": "pile_on"}).horde and not NetLan.picked({"horde": false}, {"net_mode": "pile_on"}).horde,
		"duel: the host's Versus sends a one-on-one without a Pile-On's waves and attack speed; no pick, or Pile-On, is sent as composed")
	var good: Dictionary = NetOffer.of(4242, {"p1": false, "p2": false}, DUEL.setup)
	for row in [["horde", "no", "the mode"], ["horde", 1, "the mode"], ["redraw", "yes", "the planet's draw"]]:
		ok(NetOffer.check(_withSetup(good, row[0], row[1])) == row[2], "duel: an offer whose %s is not true or false is refused" % row[0])
	DirStick.throwForce = keepThrow
	ticks = keepT


func _duelRun(pname: String, x: float) -> void:
	ticks = 2100
	var card: Array = [{}]
	var states: Array = [{}, {}]   # per PC: tick -> the two fighters' states after it, as it last ran
	var sends: Array = [{}, {}]    # per PC: tick -> "who family" of a full send in it, as it last ran
	var first: Array = [{}]        # the first match as it stood before Play again
	var waited: Array = []         # the match-over files, before and after the second PC's card is up (the lan run)
	var shut: Array = [null, null]  # closing the window (the other run): mid-match, then inside the match-over file's wait
	var shutDir: String = OS.get_user_data_dir().path_join("lan_check_closing")
	var stage := func(S: SimState, t: int) -> void:
		for w in DUEL_THROWS:
			if t < int(w[0]) - 5 or t > int(w[1]) + 30:
				continue
			var A = S.fighters[int(w[3])]
			var D = S.fighters[1 - int(w[3])]
			if D.state == "launched":
				return
			A.x = x
			D.x = SimWrap.wrap(x + float(w[2]) * 95.0)
			for f in [A, D]:
				f.y = WorldTerrain.groundY(S, f.x)
				f.vx = 0.0
				f.vy = 0.0
			A.ki = 100.0
	var note := func(pc: int, S: SimState, t: int) -> void:
		states[pc][t] = [String(S.fighters[0].state), String(S.fighters[1].state)]
		sends[pc].erase(t)
		for e in S.out.fx:
			if String(e.type) == "cue" and String(e.kind) == "stick_full_send":
				sends[pc][t] = "%d %s" % [int(e.actor), String(e.source)]
	var look := func(lans, _p) -> void:
		var sa: NetSession = lans[0].net.session
		var sb: NetSession = lans[1].net.session
		sa.hashesDone()
		sb.hashesDone()
		var hb: Dictionary = {}
		for c in sb.hashFinal:
			hb[int(c[0])] = String(c[1])
		var same: int = 0
		var diff: int = 0
		for c in sa.hashFinal:
			if hb.has(int(c[0])):
				same += 1 if hb[int(c[0])] == String(c[1]) else 0
				diff += 0 if hb[int(c[0])] == String(c[1]) else 1
		first[0] = {"same": same, "diff": diff, "desync": not (sa.desync.is_empty() and sb.desync.is_empty()), "ended": SimCore.ended(lans[0].gameHost.S) and SimCore.ended(lans[1].gameHost.S),
			"seed": lans[0].seed, "rollbacks": [sa.rollbacks, sb.rollbacks], "depth": maxi(sa.maxDepth, sb.maxDepth), "stalls": [sa.stalls, sb.stalls], "frame": sa.frame}
		if pname == "lan":   # the match-over file: the first PC (no HUD) has its own; the second (told it has one) has none until its card is up, then one
			var overs := func(l) -> int: return (l.saves as Array).filter(func(n): return String(n).contains("-over")).size()
			var got: Array = [overs.call(lans[0]), overs.call(lans[1])]
			for i in range(2):
				lans[1].cardUp("over")
				got.append(overs.call(lans[1]))
			waited.append(got)
		else:          # no card ever: the window is closed while the second PC's file still waits for one
			var overs2 := func() -> Array: return (lans[1].saves as Array).filter(func(n): return String(n).contains("-over"))
			var had: int = (overs2.call() as Array).size()
			lans[1].closing()
			lans[1].closing()
			MatchRecorder.flush()
			var names: Array = overs2.call()
			var d = JSON.parse_string(FileAccess.get_file_as_string(shutDir.path_join(String(names[0])))) if names.size() == 1 else null
			shut[1] = [had, names.size(), d is Dictionary and d.has("replay") and not (d.replay.inputs as Array).is_empty() and d.replay.has("final")]
	var see := func(lans, _p) -> void:
		card[0] = lans[1].netState(lans[1].clock.call())
		lans[1].cardsTold = true
		if pname != "lan":
			var had2: int = (lans[1].saves as Array).size()
			lans[1].closing()
			shut[0] = [(lans[1].saves as Array).size() - had2, lans[1].get("_cancelled")]
	var r := _run(pname, true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"offer": DUEL, "warnUntil": 240, "stage": stage, "note": note, "koAt": 1000, "again": [1600, 1640],
		"throws": [[DUEL_THROWS[0]], [DUEL_THROWS[1]]], "at": {239: see, 1590: look}, "saveDir": "" if pname == "lan" else shutDir})
	var m: Dictionary = card[0].get("match", {})
	ok(card[0].get("state") == "join_warning" and m.get("mode") == "duel" and not m.has("waves") and not m.has("pace"), "duel, %s: the joiner's card says it is a one-on-one before they accept (%s, %s)" % [pname, str(card[0].get("state")), str(m.get("mode"))])
	var f: Dictionary = first[0]
	print("  duel %s: %s" % [pname, str(f)])
	ok(not f.is_empty() and not r.lans[0].gameHost.S.hordeOn and not r.lans[1].gameHost.S.hordeOn and f.ended and not f.desync and f.same > 5 and f.diff == 0,
		"duel, %s: both PCs played the one-on-one to its K.O. and agree (%d full-state checkpoints the same, %d not)" % [pname, f.get("same", 0), f.get("diff", -1)])
	for w in DUEL_THROWS:
		var got: Array = []
		for pc in range(2):
			var ts: Array = sends[pc].keys().filter(func(t): return t >= int(w[0]) and t <= int(w[1]) + 60)
			ts.sort()
			var off: int = -1
			for t in range(int(w[1]), int(w[1]) + 60):
				if off < 0 and states[pc].has(t) and states[pc][t][1 - int(w[3])] == "launched":
					off = t
			got.append([ts, ts.map(func(t): return sends[pc][t]), off])
		ok(got[0] == got[1] and got[0][1] == ["%d throw" % int(w[3])] and got[0][2] >= 0,
			"duel, %s: player %d throws player %d: one throw, the same on both PCs, and the other leaves at the same tick (first PC %s, second %s)" % [pname, int(w[3]) + 1, 2 - int(w[3]), str(got[0]), str(got[1])])
	if pname != "lan":
		ok(f.get("rollbacks", [0, 0])[0] > 0 and f.get("rollbacks", [0, 0])[1] > 0, "duel, %s: both PCs rolled back on the way (%s, at most %d ticks)" % [pname, str(f.get("rollbacks")), f.get("depth", 0)])
	if pname == "lan":
		ok(waited == [[1, 0, 1, 1]], "a network match-over file waits for its card where there is a HUD, and is written once (%s)" % str(waited))
	else:
		ok(shut[0] == [0, false], "closing the window in an ordinary network match writes nothing and leaves the match alone (%s)" % str(shut[0]))
		ok(shut[1] == [0, 1, true], "a finished network match closed while its file still waits for the card has the file, whole, and once (%s)" % str(shut[1]))
	var na: NetLan = r.lans[0]
	var nb: NetLan = r.lans[1]
	ok(na.rematches == 1 and nb.rematches == 1 and na.seed == nb.seed and na.seed != int(f.get("seed", na.seed)) and not na.gameHost.S.hordeOn and not nb.gameHost.S.hordeOn
		and na.net.session.desync.is_empty() and nb.net.session.desync.is_empty() and na.net.session.checksMatched > 0,
		"duel, %s, Play again: the next match is a one-on-one again on both, with a new seed, and they agree" % pname)
	_close(r)


## The random planet (data/biomes/world.json random, turned on here): the host draws one, the joining PC builds the host's planet and start, and Play again draws another
## from the new match's seed on both.
func _drawRows() -> void:
	var keepT: int = ticks
	var wasMode: String = WorldDefault.mode()
	var wasRandom: bool = WorldDefault.K_RANDOM
	var wasStarts = WorldStarts.data().get("enabled")
	ok(not NetLan.marked({}, {}).has("redraw") or wasRandom, "draw: with the random switch off nothing is marked")
	WorldDefault.setForTest("planet", true)
	WorldStarts.data()["enabled"] = true
	ok(NetLan.marked({}, {}).has("redraw") and not NetLan.marked({}, {"planet": 5}).has("redraw"), "draw: a drawn planet is marked, a picked one is not")
	ok(NetLan.marked({}, {"planet": 5, "ground": "surprise"}).has("redraw") and not NetLan.marked({}, {"planet": 5, "ground": "beds"}).has("redraw"),
		"draw: with a ground row, the planet it drew is marked on surprise and kept for a kind picked by hand")
	ok(not NetLan.redraw({"redraw": true, "planet": 4, "startKind": "beds"}, 5).has("startKind"), "draw: a planet drawn again drops the last one's word for its ground")
	var bad: Array = []   # [the seed, the planet just played] the rule goes wrong for
	for sd in range(1, 301):
		for last in [7, int(WorldDefault.draw(sd)[0])]:
			var one: Dictionary = NetLan.redraw({"redraw": true, "planet": last}, sd)
			var two: Dictionary = NetLan.redraw({"redraw": true, "planet": last}, sd)
			var own: int = int(WorldDefault.draw(sd)[0])
			if int(one.planet) == last or int(one.planet) != int(two.planet) or int(one.touch) != int(two.touch) or (own != last and int(one.planet) != own):
				bad.append([sd, last])
	ok(bad.is_empty(), "draw: over 300 seeds Play again never lands on the planet just played, the same seed gives both PCs the same one, and a seed that draws another keeps its own (%s)" % str(bad.slice(0, 4)))
	var seedA: int = 1   # a first match whose next seed would draw the same planet again
	while seedA < 9999 and (int(WorldDefault.draw(seedA)[0]) == 7 or int(WorldDefault.draw(SimRng.deriveSeed(seedA, "rematch"))[0]) != int(WorldDefault.draw(seedA)[0])):
		seedA += 1
	var seedB: int = SimRng.deriveSeed(seedA, "rematch")
	var lastA: int = int(WorldDefault.draw(seedA)[0])
	ok(int(WorldDefault.draw(seedB)[0]) == lastA, "draw: staged (the next match's own seed draws planet %d again)" % lastA)
	var su: Dictionary = {"v2": [true, true], "assists": [[], []], "intro": false, "horde": false, "planetSize": "medium"}
	su.merge(WorldDefault.part(seedA))
	var st: Dictionary = WorldStarts.baked(su)
	ok(not st.is_empty(), "draw: World has a baked start for the drawn planet %d" % int(su.planet))
	if not st.is_empty():
		su["arena"] = st.arena
	su = NetLan.marked(NetLan.picked(su, {"net_mode": "duel"}), {})
	var first: Array = [{}]
	var look := func(lans, _p) -> void:
		first[0] = _drawn(lans)
	ticks = 1100
	var r := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"offer": {"seed": seedA, "setup": su}, "koAt": 200, "again": [600, 640], "at": {590: look}})
	var next: Dictionary = _drawn(r.lans)
	for row in [[first[0], lastA, "the first match"], [next, int(NetLan.redraw({"redraw": true, "planet": lastA}, seedB).planet), "after Play again"]]:
		var g: Dictionary = row[0]
		ok(not g.is_empty() and g.setups and g.planet == [int(row[1]), int(row[1])] and g.arena and g.same > 0 and g.diff == 0 and g.clean,
			"draw, %s: both PCs play planet %d, drawn off that match's seed, on its baked start, and agree (%s)" % [row[2], int(row[1]), str(g)])
	ok(r.lans[0].rematches == 1 and r.lans[1].rematches == 1 and int(first[0].get("planet", [0])[0]) != int(next.get("planet", [0])[0]), "draw: Play again moved both to another planet, though the next match's own seed draws the same one")
	_close(r)
	var kept: Array = [{}]
	var look2 := func(lans, _p) -> void:
		kept[0] = _drawn(lans)
	r = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"offer": {"seed": seedA, "setup": su}, "koAt": 200, "again": [600, 640], "choices": [["", "fresh"], ["", ""]], "at": {590: look2}})
	var held: Dictionary = _drawn(r.lans)
	ok(r.lans[0].rematches == 1 and r.lans[1].rematches == 1 and r.lans[0].seed == seedA and r.lans[1].seed == seedA and held.get("planet") == kept[0].get("planet") and held.get("same", 0) > 0 and held.get("diff", 1) == 0,
		"draw: with the same start asked for, a drawn planet is kept: the same planet and seed again, and they agree (%s)" % str(held))
	_close(r)
	WorldDefault.setForTest(wasMode, wasRandom)
	WorldStarts.data()["enabled"] = wasStarts
	ticks = keepT


## What the two PCs are on: the planet of each state, whether the setups are one and the baked start is that planet's, and the full-state checkpoints both hold.
func _drawn(lans: Array) -> Dictionary:
	var a: NetLan = lans[0]
	var b: NetLan = lans[1]
	if a.net == null or b.net == null or a.net.session == null or b.net.session == null:
		return {}
	var sa: NetSession = a.net.session
	var sb: NetSession = b.net.session
	sa.hashesDone()
	sb.hashesDone()
	var hb: Dictionary = {}
	for c in sb.hashFinal:
		hb[int(c[0])] = String(c[1])
	var same: int = 0
	var diff: int = 0
	for c in sa.hashFinal:
		if hb.has(int(c[0])):
			same += 1 if hb[int(c[0])] == String(c[1]) else 0
			diff += 0 if hb[int(c[0])] == String(c[1]) else 1
	var su: Dictionary = (a.gameHost.setup_used as Dictionary).duplicate(true)
	var bare: Dictionary = su.duplicate(true)
	bare.erase("arena")
	var want: Dictionary = WorldStarts.baked(bare)
	return {"planet": [int(WorldDefault.describe(a.gameHost.S).planet), int(WorldDefault.describe(b.gameHost.S).planet)], "setups": JSON.stringify(su, "", true) == JSON.stringify(b.gameHost.setup_used, "", true),
		"arena": not want.is_empty() and su.has("arena") and JSON.stringify(su.arena, "", true) == JSON.stringify(want.arena, "", true), "same": same, "diff": diff, "clean": sa.desync.is_empty() and sb.desync.is_empty()}


func _buildRows() -> void:
	for row in [["1a2b3c4", "9f8e7d6"], ["1a2b3c4", "1a2b3c4"], ["1a2b3c4", ""], ["", "9f8e7d6"]]:
		_w0 = null   # each pair its own world: a pair that agrees steps it
		var p: Array = _worldPair("", row)
		var a: NetHandshake = p[0].hs
		var b: NetHandshake = p[1].hs
		if row[0] != row[1] and row[0] != "" and row[1] != "":
			ok(a.failReason == "version" and b.failReason == "version" and p[0].session == null and p[1].session == null,
				"builds: %s and %s are refused on both PCs, on the version card ('%s' and '%s')" % [row[0], row[1], a.failed.left(60), b.failed.left(60)])
		else:
			ok(a.failed == "" and b.failed == "" and a.done() and b.done(), "builds: '%s' and '%s' play ('%s', '%s')" % [row[0], row[1], a.failed.left(60), b.failed.left(60)])
	_w0 = null
	print("  builds: another commit refused; the same commit, or a PC with no stamp, plays")


## The worlds in the hello (NetWorld): each change to the second PC's world, made after its build and before the hello, is refused on
## both PCs with the testers' sentence and the part named; then a clean pair agrees.
func _worldRows() -> void:
	for row in [["ground", "the ground", ""], ["moved", "the towns, laid another way", ""], ["fewer", "the towns, ", " buildings here and "], ["match", "the match at its first tick", ""]]:
		var p: Array = _worldPair(String(row[0]))
		var a: NetHandshake = p[0].hs
		var b: NetHandshake = p[1].hs
		print("  worlds, the second PC's %-6s: '%s' and '%s'; %s against %s" % [row[0], a.worldDiff, b.worldDiff, NetWorld.line(a.world), NetWorld.line(b.world)])
		ok(a.failed == NetHandshake.DIFFERENT_WORLDS and b.failed == NetHandshake.DIFFERENT_WORLDS and a.worldDiff.begins_with(String(row[1])) and b.worldDiff.begins_with(String(row[1])) and (String(row[2]) == "" or String(row[2]) in a.worldDiff) and p[0].session == null and p[1].session == null,
			"worlds: a different %s is refused on both PCs, naming '%s'" % [row[0], row[1]])
		ok(a.failReason == "world" and b.failReason == "world", "worlds: the reason for UI's card is world (%s, %s)" % [a.failReason, b.failReason])
		if row[0] == "moved":
			ok(a.world.s == b.world.s, "worlds: a far building moved leaves SimHash at tick 0 as it was, so only the towns part can see it")
		_worldClose(p)
	var c: Array = _worldPair("")   # last: the only pair that starts a session, on the first PC's world
	var w0: Dictionary = c[0].hs.world
	ok(c[0].hs.done() and c[1].hs.done() and c[0].hs.failed == "" and w0.has("g") and w0.has("t") and w0.has("s") and w0.has("n") and NetWorld.differs(w0, c[1].hs.theirWorld) == "" and NetWorld.differs(c[1].hs.world, c[0].hs.theirWorld) == "",
		"worlds: a clean pair agrees, with all four parts sent (%s)" % NetWorld.line(w0))
	print("  worlds, a clean pair: both started; %s" % NetWorld.line(w0))
	_worldClose(c)
	_worldDone()


## Two PCs' hosts over the lan link, with only the hello run (a few simulated seconds): the first PC's world built once and kept for
## every row; the second PC's built fresh and changed after its build by `change` ("": none; "ground": one column a unit higher;
## "moved": a far building a unit over; "fewer": the last building gone; "match": the second fighter a unit over).
func _worldPair(change: String, commits: Array = []) -> Array:
	var prof: Dictionary = NetLoopback.PROFILES["lan"]
	var ab := NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 21)
	var ba := NetLoopback.Link.new(float(prof.ping) * 0.5, float(prof.jitter), float(prof.loss), 23)
	var setup: Dictionary = {"v2": [true, true], "assists": [[], []], "intro": false, "horde": false}
	var hosts: Array = []
	for k in range(2):
		var S: SimState = _w0
		if k == 1 or _w0 == null:
			S = SimCore.createSim()
			SimCore.newMatch(S, NetLan.SEED, NetLan.AI, setup)
			if k == 0:
				_w0 = S
		if k == 1:
			match change:
				"ground":
					var base: PackedFloat32Array = S.base
					base[0] += 1.0
					S.base = base
				"moved":
					S.buildings[S.buildings.size() - 1].x += 1.0   # the last one: a far building on a field world (World's), which SimHash skips while nothing has touched it
				"fewer":
					S.buildings.pop_back()
				"match":
					S.fighters[1].x = SimWrap.wrap(S.fighters[1].x + 1.0)
		var key: String = NetHandshake.keyOf(NetLan.SEED, NetLan.AI, setup)
		hosts.append(NetHost.new(NetLinkTransport.new(ab if k == 0 else ba, ba if k == 0 else ab, true), S, k, key, NetDelay.device(1.0), NetBot.new(NetLan.SEED, k)))
	for k in range(commits.size()):
		hosts[k].hs.commit = commits[k]
	var now: float = 0.0
	for f in range(600):   # ten simulated seconds at most: the handshake's pings take up to 3
		now += 1000.0 / 60.0
		for h in hosts:
			h.frame(now, 0)
		if hosts.all(func(h): return h.hs.done() or h.hs.failed != ""):
			break
	return hosts


## The hosts closed and the second PC's world let go (the first's is kept for the next row: _worldDone).
func _worldClose(hosts: Array) -> void:
	for h in hosts:
		h.close()
	SimCore.dispose(hosts[1].S)


func _worldDone() -> void:
	if _w0 != null:
		SimCore.dispose(_w0)
		_w0 = null


## A row's two matches let go. Each PC's session is closed first: its saved copies of the match point at each other, so nothing else frees
## them, and without this every session of the run stayed in memory (4.6 GB by the Pile-On rows, 2026-12-22). Then the link lets its host
## go, since the host's callbacks point back at the link.
func _close(r: Dictionary) -> void:
	for l in r.lans:
		if l.net != null:
			l.net.close()
			l.net = null
		SimCore.dispose(l.gameHost.S)


func _init() -> void:
	if OS.get_cmdline_user_args().has("--only-struggle"):   # that row alone; red when it is
		_struggleRow()
		quit(0 if fails == 0 else 1)
		return
	var negative: bool = false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks = int(a.substr(8))
		elif a == "--negative-control":
			negative = true
	if negative:
		var r := _run("lan", false, true)
		var lost: int = _lost(r.lans[0].net.session, 0, r.live[0]) + _lost(r.lans[1].net.session, 1, r.live[1])
		print("control, no freeze rule: %d presses landed on a frozen tick" % lost)
		ok(lost >= 3, "with the freeze rule off, presses must land on frozen ticks (%d)" % lost)
		_close(r)
		r = _run("lan", true, false)
		print("control, the session clears its output: %d fx events reached the game" % (r.fx[0] + r.fx[1]))
		ok(r.fx[0] + r.fx[1] == 0, "with the session clearing its output, the game must get none")
		_close(r)
		r = _run("lan", true, false, 0, true)
		var os0: Array = _otherSeen(r, 0)
		var os1: Array = _otherSeen(r, 1)
		print("control, two fights, the session clears its output: the other fight's events seen %d and %d" % [os0[2], os1[2]])
		ok(os0[2] + os1[2] == 0, "with the session clearing its output, nothing of the other fight's must stay for the picture")
		_close(r)
		r = _run("lan", true, true, 0, true, true, true, -1, true, [[100, "p1", "p2"]], false)
		var cl: NetLan = r.lans[0]
		print("control, two fights, hits across, the first player out, his PC kept on his fight: it holds fight %d, his partner's is %d" % [cl.gameHost.S.stage.cur, SimStage.fightOf(cl.gameHost.S, _body(cl.gameHost.S, "p3"))])
		ok(cl.gameHost.S.stage.cur != SimStage.fightOf(cl.gameHost.S, _body(cl.gameHost.S, "p3")), "kept on his finished fight, a PC must be caught not showing the partner's")
		_close(r)
		r = _run("p120", true, true, 0, true, true, true, -1, true, [], true, true, -1, 0, {"followInIdle": false, "pauseEvery": 61, "pauseLen": 12})
		print("control, 2v2 together, pauses on p120 that don't put the view back (%d frames paused): the paused PC began %d frames off its standing player's fight" % [r.paused, r.ownLive[1]])
		ok(r.ownLive[1] > 0, "a pause whose rollback leaves fight 0 in S must be caught showing it while the player stands")
		_close(r)
		var savedN: int = ticks
		ticks = 240
		NetHandshake.capDelay = false
		r = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"hostile": "delay"})
		NetHandshake.capDelay = true
		var dd: int = r.lans[0].net.session.delay if r.lans[0].net.session != null else -1
		print("control, CD-10, a hello asking for 100,000 ticks with the cap off: the first PC agreed %d" % dd)
		ok(dd > NetHandshake.MAX_DELAY, "with the cap off, the huge wait must be taken")
		_close(r)
		ticks = 600
		NetHost.check = false
		r = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"hostile": "slot", "hostileFrom": 200})
		var refusedThere: int = r.lans[0].net.session.takeoverRefused if r.lans[0].net.session != null else 0
		print("control, CD-10, a takeover of slot 200 with the host's checks off: it reached the session, which refused it %d time(s) (slot 200 taken: %s)" % [refusedThere, str(r.lans[0].net.session.aiFrom.has(200))])
		ok(refusedThere > 0, "with the host's checks off, the bad slot must reach the session (which refuses it)")
		_close(r)
		r = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"hostile": "flood", "hostileFrom": 200, "floodN": 4})
		NetHost.check = true
		var held: int = r.lans[0].net.session.inputs[1].size() if r.lans[0].net.session != null else 0
		print("control, CD-10, a flood of far-ahead inputs with the checks off: the first PC holds %d of the second's inputs after %d ticks" % [held, r.lans[0].net.session.frame])
		ok(held > 10000, "with the checks off, the flood must fill the session")
		_close(r)
		ticks = 1500
		r = _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"goneAt": 600, "dropAfter": 1000.0, "handOver": false})
		print("control, CD-10, the second PC gone at frame 600 with the hand-over off: the first PC stopped at tick %d" % r.lans[0].net.session.frame)
		ok(r.lans[0].net.session.frame < 600 + 2 * NetLan.LAN_AHEAD + 10, "with the hand-over off, a gone PC must freeze the match")
		_close(r)
		ticks = savedN
		# Every shared setup names its match, so none turns into a Pile-On the day the switch goes on (data/fight/horde.json).
		# NetTrial.SETUP leaves it out on purpose: its switches are laid over a match, and that setup names it (trial.gd).
		for named in [["NetLan.SETUP", NetLan.SETUP], ["NetLan.SETUP2", NetLan.SETUP2], ["NetLan.SETUP2X", NetLan.SETUP2X], ["NetTrial.SETUP", NetTrial.SETUP]]:
			if named[0] != "NetTrial.SETUP":
				ok((named[1] as Dictionary).has("horde"), "%s names no \"horde\"" % named[0])
		var bare: Dictionary = NetLan.SETUP.duplicate(true)
		bare["power"] = false   # the word off, not left out: with the model on in the data (GW1a), a setup without the word plays it anyway
		var bp: Array = _setupPower(bare)
		print("control, a LAN setup with its power word off: the model on %s, travel %.2f" % [str(bp[0]), bp[1]])
		ok(not bp[0], "a LAN setup with its power word off must be caught with the model off")
		var noSlip: Dictionary = NetLan.SETUP.duplicate(true)
		noSlip["slip"] = false
		var sp: Array = _setupPower(noSlip)
		print("control, a LAN setup with its slip word off: the model, dash and slip on %s" % str(sp[0]))
		ok(not sp[0], "a LAN setup with the slip's brake off must be caught")
		var saveTo: String = OS.get_user_data_dir().path_join("lan_check_saved")
		DirAccess.make_dir_recursive_absolute(saveTo)
		var keepN: int = ticks
		ticks = 1200
		r = _run("p120", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"pure": true, "saveDir": saveTo})
		var bent: Dictionary = _savedPlay(r, saveTo, func(d: Dictionary) -> void:
			var ins: Array = d.replay.inputs
			for i in range(ins.size() / 2, ins.size()):   # one input after tick 200 becomes another real one (a valid intent, a different press)
				if int(ins[i][0]) > 200 and ins[i][2] != null and ins[0][2] != null and (ins[0][2] != ins[i][2] or ins[0][3] != ins[i][3]):
					ins[i][2] = ins[0][2]
					ins[i][3] = ins[0][3]
					break)
		print("control, a saved match with one input changed: play back %s" % str(bent.reasons))
		ok(not bool(bent.ok), "a saved match with one input changed must fail to play back")
		_close(r)
		r = _run("p120", true, true, 0, true, true, true, -1, true, [], true, true, -1, 0, {"pure": true, "saveDir": saveTo, "goneAt": 600, "dropAfter": 1000.0})
		var wrongSeat: Dictionary = _savedPlay(r, saveTo, func(d: Dictionary) -> void:
			for tg in d.replay.toggles:
				tg[1] = 1.0)   # the session's index of the gone PC's player, as before the fix: a computer's body
		print("control, a saved 2v2 with the gone seat's toggle on the session's index: play back %s" % str(wrongSeat.reasons))
		ok(not bool(wrongSeat.ok), "a dropped seat's toggle on the session's index must fail to play back")
		_close(r)
		ticks = keepN
		var blind: Dictionary = _stampRows(saveTo, true)
		print("control, A-NET-05 with the build check left out: the foreign LAN save played %s (reason \"%s\", to tick %d of %d)" % [str(blind.foreignOk), blind.foreignWhy, blind.foreignTo, blind.ticks])
		ok(bool(blind.foreignOk) and int(blind.foreignTo) == int(blind.ticks), "with the build check left out, the foreign LAN save must play to its last tick")
		var lh: Dictionary = _hashRows(saveTo, false, true)
		print("control, the checkpoint hash of the present state: the saved replays the old path's %s" % str(lh.same))
		ok(not bool(lh.same), "a checkpoint hash of the present state must change the saved replays")
		r = _run("lan", true, true, 0, true, false)
		print("control, two fights, S not moved to the player's fight: %d frames held the wrong one" % r.wrongFight)
		ok(r.wrongFight > 0, "with S not moved, a PC must be caught holding the wrong fight")
		_close(r)
		r = _run("lan", true, true, 0, true, true, false)
		print("control, two fights, no map of players to slots: the second player's fighter's last blow is at %.3f" % _acted(r.lans[1]))
		ok(_acted(r.lans[1]) <= 0.0, "with no map, the second player's fighter must never act")
		_close(r)
		r = _run("lan", true, true, 0, true, true, true, 0, false)
		var hisNow: float = SimStage.bodies(r.lans[0].gameHost.S).filter(func(f): return f.keys == "p1")[0].lastAtkT
		print("control, two fights, inputs left on the slot after a trade at tick %d: his last blow at %.3f, the last before the trade at %.3f" % [r.traded, hisNow, r.actedBefore])
		ok(r.traded > 0 and hisNow <= r.actedBefore + 0.5, "with inputs left on the slot, the traded player must stop acting")
		_close(r)
		NetHandshake.worldBlind = true
		var wb: Array = _worldPair("ground")
		NetHandshake.worldBlind = false
		print("control, the hello's worlds not compared, the second PC's ground one unit higher in one column: done %s and %s, failed '%s' and '%s'" % [wb[0].hs.done(), wb[1].hs.done(), wb[0].hs.failed, wb[1].hs.failed])
		ok(wb[0].hs.done() and wb[1].hs.done() and wb[0].hs.failed == "" and wb[1].hs.failed == "", "with the worlds not compared, two PCs on different ground must start")
		_worldClose(wb)
		_worldDone()
		NetLan.desyncSaves = false
		var od: Array = _outOfStep()
		NetLan.desyncSaves = true
		print("control, out of step with the save off: found %s and %s, reports '%s' and '%s'" % [od[0], od[1], od[2], od[3]])
		ok(od[0] and od[1] and od[2] == "" and od[3] == "", "with the save off, an out-of-step match must leave no report of its own")
		NetLan.adoptKeeps = true
		var ka := _run("lan", true, true, 0, false, true, true, -1, true, [], true, false, -1, 0, {"offer": OFFER})
		NetLan.adoptKeeps = false
		var kh: Array = [ka.lans[0].net.hs, ka.lans[1].net.hs]
		print("control, a joiner that answers the host's offer but keeps its own match: failed '%s' and '%s'; sessions %s and %s" % [kh[0].failed.left(60), kh[1].failed.left(60), ka.lans[0].net.session != null, ka.lans[1].net.session != null])
		ok(kh[0].failed != "" and kh[1].failed != "" and ka.lans[0].net.session == null and ka.lans[1].net.session == null, "a joiner that keeps its own match must be refused on both PCs")
		_close(ka)
		var keepS: int = ticks
		ticks = 300
		NetLan.statesOff = true
		var so := _run("lan", true, true)
		NetLan.statesOff = false
		ticks = keepS
		print("control, the net_state events off: the PCs raised %d and %d states" % [so.lans[0].stateLog.size(), so.lans[1].stateLog.size()])
		ok(so.lans[0].stateLog.is_empty() and so.lans[1].stateLog.is_empty(), "with the events off, no state may reach UI, and the state rows would fail")
		_close(so)
		NetHandshake.choiceBlind = true
		var cp := _choiceRun([["", "fresh"], ["PROTAGONIST", ""]])
		NetHandshake.choiceBlind = false
		var cn: Dictionary = _next(cp)
		print("control, the other PC's choice not read: %s" % str(cn))
		ok(cn.who != [["RIVAL", "PROTAGONIST"], ["RIVAL", "PROTAGONIST"]] or cn.swapped != [true, true], "with the other PC's choice not read, the friend's pick must be lost")
		_close(cp)
		NetLan.sameBlind = true
		var cs := _choiceRun([["", "fresh"], ["", ""]])
		NetLan.sameBlind = false
		var sn: Dictionary = _next(cs)
		print("control, the same start ignored: %s" % str(sn))
		ok(not sn.same, "with the same start ignored, a new seed must be drawn")
		_close(cs)
		NetHandshake.commitBlind = true
		_w0 = null
		var cb: Array = _worldPair("", ["1a2b3c4", "9f8e7d6"])
		NetHandshake.commitBlind = false
		_w0 = null
		print("control, the builds not compared: failed '%s' and '%s'" % [cb[0].hs.failed.left(60), cb[1].hs.failed.left(60)])
		ok(cb[0].hs.failed == "" and cb[1].hs.failed == "", "with the builds not compared, two commits must play, and the builds row would fail")
		NetHandshake.holdIgnored = true
		var hi: Dictionary = _warnRun()
		NetHandshake.holdIgnored = false
		print("control, the warning gate ignored: at frame 240 sessions %s and %s" % [hi.warn[0] if hi.warn.size() > 1 else "?", hi.warn[1] if hi.warn.size() > 1 else "?"])
		ok(hi.warn.size() > 1 and bool(hi.warn[1]), "with the warning gate ignored, the joining PC's match must start before its player read the warning")
		_close(hi)
		NetDiscovery.checkOff = true
		var bad: Array = _findOnBus()
		NetDiscovery.checkOff = false
		print("control, discovery with the answer checks off: the joiner listed %d game(s)" % bad.size())
		ok(bad.size() > 1, "with the answer checks off, a spoofed or malformed answer must be listed, and the discovery row would fail")
		NetHandshake.roundBlind = true
		var rb: Dictionary = _rematchRun(true, [-1, -1])
		NetHandshake.roundBlind = false
		var rbOk: bool = _rematched(rb)
		print("control, a rematch with its again lost and the rounds not told apart: rematches %d and %d, failed '%s' and '%s', agreed %s" % [rb.lans[0].rematches, rb.lans[1].rematches, rb.lans[0].net.hs.failed.left(40), rb.lans[1].net.hs.failed.left(40), rbOk])
		ok(not rbOk, "with the rounds not told apart, the rematch whose again was lost must fail")
		_close(rb)
		NetLan.rematchWaitOld = true
		var ow: Dictionary = _againRun([150, 60], 1, -1, true)
		NetLan.rematchWaitOld = false
		print("control, a joiner's 15 s counted from its first call: its card failed %s, the joiner's states %s" % [str(ow.failed), str(ow.states.slice(-3))])
		ok(bool(ow.failed), "counted from the first call, a joiner that builds first must give up on the rematch's link")   # (the card: the in-memory link stays open where ENet's would close)
		_close(ow)
		NetLan.againOnce = true
		var oo: Dictionary = _againRun([60, 60], 0, 1)
		NetLan.againOnce = false
		print("control, again said once and the joiner's lost: rematches %d and %d" % [oo.lans[0].rematches, oo.lans[1].rematches])
		ok(int(oo.lost) == 1 and oo.lans[0].rematches == 0 and not _againStarted(oo, [60, 60]), "with again said once, its loss must leave both PCs waiting")
		_close(oo)
		NetLan.rematchMeasures = true
		var om: Dictionary = _againRun([60, 150], 1)
		NetLan.rematchMeasures = false
		print("control, the rematch measuring the link again while the other PC builds: input wait %d then %d" % [int(om.delays[0]), int(om.delays[1])])
		ok(int(om.delays[0]) > 0 and int(om.delays[1]) > int(om.delays[0]), "with the rematch measuring again, a slower first presser must raise the input wait")
		_close(om)
		NetLan.againLoose = true
		var al: Dictionary = _takenBackRun(1, true)
		NetLan.againLoose = false
		print("control, Play again kept on an end taken back: back %s, one press %s" % [str(al.seen.back), str(al.seen.one)])
		ok(al.seen.back.want[0] and int(al.seen.back.heard[1]) == 0 and al.seen.one.rematches == [1, 1], "with the rule before it, the friend's press alone must start the next match, and the taken-back rows would fail")
		_close(al)
		NetLan.rfBlind = true
		var rfb: Dictionary = _rfRun(1)
		NetLan.rfBlind = false
		print("control, the Reduce flashing gate ignored, the joiner's off to frame 200: at frame 199 sessions %s and %s" % [rfb.rf[0] if rfb.rf.size() > 1 else "?", rfb.rf[1] if rfb.rf.size() > 1 else "?"])
		ok(rfb.rf.size() > 1 and bool(rfb.rf[1]), "with the gate ignored, a PC with Reduce flashing off must start its match")
		_close(rfb)
		_pileOnControl()
		print("LAN: %d check(s) failed" % fails)
		quit(0 if fails == 0 else 1)
		return
	for pname in ["lan", "p120"]:
		var r := _run(pname, true, true)
		var a: NetSession = r.lans[0].net.session
		var b: NetSession = r.lans[1].net.session
		ok(a != null and b != null, "%s: both sessions started" % pname)
		var end: int = mini(a.frame, b.frame)
		ok(end > ticks / 2, "%s: the match ran (%d ticks)" % [pname, end])
		ok(a.desync.is_empty() and b.desync.is_empty() and a.checksMatched > 0, "%s: checkpoints: desync %s %s, matched %d" % [pname, str(not a.desync.is_empty()), str(not b.desync.is_empty()), a.checksMatched])
		for k in range(2):
			var s: NetSession = r.lans[k].net.session
			var pl: Player = r.players[k]
			var inMine: int = _pressesIn(s, k).size()
			ok(inMine == pl.sent, "%s: peer %d's inputs hold %d presses, and %d went" % [pname, k, inMine, pl.sent])
			ok(pl.made - pl.sent <= 1 and pl.sent > 20, "%s: peer %d pressed %d, %d went" % [pname, k, pl.made, pl.sent])
			var lost: int = _lost(s, k, r.live[k])
			# A freeze a press couldn't foresee (it began after the press went) can still eat it; a rollback's re-run too. Those are few.
			ok(lost * 10 <= pl.sent, "%s: peer %d: %d of %d presses landed on a frozen tick" % [pname, k, lost, pl.sent])
			print("  %-5s peer %d: pressed %d, went %d, on a frozen tick %d, fx to the game %d, rollbacks %d" % [pname, k, pl.made, pl.sent, lost, r.fx[k], s.rollbacks])
		ok(r.fx[0] > 0 and r.fx[1] > 0, "%s: fx reached the game (%d, %d)" % [pname, r.fx[0], r.fx[1]])
		if pname == "lan":
			ok(a.rollbacks == 0 and b.rollbacks == 0, "lan: no rollbacks (%d, %d)" % [a.rollbacks, b.rollbacks])
			ok(r.fx[0] == r.fx[1], "lan: both peers' games got the same fx (%d, %d)" % [r.fx[0], r.fx[1]])
		_close(r)
	for pname in ["lan", "p120"]:
		var r := _run(pname, true, true, 0, true)
		var a: NetSession = r.lans[0].net.session
		var b: NetSession = r.lans[1].net.session
		ok(a != null and b != null and mini(a.frame, b.frame) > ticks / 2, "%s, two fights: the match ran" % pname)
		ok(a.desync.is_empty() and b.desync.is_empty() and a.checksMatched > 0, "%s, two fights: checkpoints: desync %s %s, matched %d" % [pname, str(not a.desync.is_empty()), str(not b.desync.is_empty()), a.checksMatched])
		ok(r.wrongFight == 0, "%s, two fights: each PC's S holds its own fight between ticks (%d wrong)" % [pname, r.wrongFight])
		if pname == "lan":
			for k in range(2):
				var os: Array = _otherSeen(r, k)
				ok(os[0] > ticks / 2 and os[1] == 0 and os[2] > 0, "lan, two fights: peer %d finds the other fight's events in its record, tick by tick as the other PC's game drew them (%d ticks, %d differ, %d events)" % [k, os[0], os[1], os[2]])
				print("  lan   two fights, peer %d: the other fight's events, %d ticks compared, %d differ, %d events" % [k, os[0], os[1], os[2]])
		for k in range(2):
			var s: NetSession = r.lans[k].net.session
			var pl: Player = r.players[k]
			var inMine: int = _pressesIn(s, k).size()
			ok(inMine == pl.sent and pl.made - pl.sent <= 1 and pl.sent > 20, "%s, two fights: peer %d pressed %d, %d went, inputs hold %d" % [pname, k, pl.made, pl.sent, inMine])
			ok(_acted(r.lans[k]) > 0.0, "%s, two fights: peer %d's fighter acted" % [pname, k])
			ok(r.fx[k] > 0, "%s, two fights: fx reached peer %d's game" % [pname, k])
			print("  %-5s two fights, peer %d: pressed %d, went %d, fx to the game %d, rollbacks %d, checks matched %d" % [pname, k, pl.made, pl.sent, r.fx[k], s.rollbacks, s.checksMatched])
		_close(r)
	for pname in ["lan", "p120"]:
		var r := _run(pname, true, true, 0, true, true, true, 0)
		var a: NetSession = r.lans[0].net.session
		var b: NetSession = r.lans[1].net.session
		var l0: NetLan = r.lans[0]
		ok(r.traded > 0, "%s, a trade: it went through (tick %d)" % [pname, r.traded])
		ok(a.desync.is_empty() and b.desync.is_empty() and a.checksMatched > 0, "%s, a trade: checkpoints: desync %s %s, matched %d" % [pname, str(not a.desync.is_empty()), str(not b.desync.is_empty()), a.checksMatched])
		var l1: NetLan = r.lans[1]
		ok(r.wrongFight == 0 and l0.gameHost.S.stage.cur == 1 and l1.gameHost.S.stage.cur == 0, "%s, a trade: each PC's S follows its player into the other fight (%d wrong, they hold fights %d and %d)" % [pname, r.wrongFight, l0.gameHost.S.stage.cur, l1.gameHost.S.stage.cur])
		ok(l0.gameHost.S.fighters[l0.hubSlot].keys == "p1", "%s, a trade: the pad is on its player's place in the pair (%d)" % [pname, l0.hubSlot])
		ok(_acted(l0) > r.actedBefore + 1.0, "%s, a trade: his presses still reach him (last blow %.3f, before the trade %.3f)" % [pname, _acted(l0), r.actedBefore])
		print("  %-5s a trade at tick %d: the PCs now hold fights %d and %d, rollbacks %d, %d" % [pname, r.traded, l0.gameHost.S.stage.cur, l1.gameHost.S.stage.cur, a.rollbacks, b.rollbacks])
		_close(r)
	for pname in ["lan", "p120"]:
		var r := _run(pname, true, true, 0, true, true, true, -1, true, [[100, "p1", "p2"]])
		var a: NetSession = r.lans[0].net.session
		var b: NetSession = r.lans[1].net.session
		var l0: NetLan = r.lans[0]
		var S0: SimState = l0.gameHost.S
		ok(a.desync.is_empty() and b.desync.is_empty() and a.checksMatched > 0, "%s, hits across, one player out: checkpoints: desync %s %s, matched %d" % [pname, str(not a.desync.is_empty()), str(not b.desync.is_empty()), a.checksMatched])
		ok(not SimCore.ended(S0) and not SimCore.ended(r.lans[1].gameHost.S), "%s, hits across, one player out: the match goes on" % pname)
		var g0 = S0.game if S0.stage.cur == 0 else S0.stage.fights[0].game
		ok(g0.ko != null and a.frame > ticks - 100 and b.frame > ticks - 100, "%s, hits across, one player out: his fight has its KO and both PCs played on past it (KO %s, frames %d, %d)" % [pname, str(g0.ko != null), a.frame, b.frame])
		ok(S0.stage.cur == SimStage.fightOf(S0, _body(S0, "p3")), "%s, hits across, one player out: his PC shows his partner's fight (%d)" % [pname, S0.stage.cur])
		ok(r.crossAt > 100 and r.partnerAt - r.crossAt == NetLan.PARTNER_TICKS, "%s, hits across, one player out: his PC keeps his own fight through the KO close-up and shows his partner's %d sim ticks after his fight's KO clock first reads %.1f (it read it at tick %d, the partner's fight at tick %d)" % [pname, NetLan.PARTNER_TICKS, NetLan.PARTNER_AT, r.crossAt, r.partnerAt])
		ok(l0._state.begins_with("You're out") and r.lans[1]._state.begins_with("Connected"), "%s, hits across, one player out: the titles (%s; %s)" % [pname, l0._state, r.lans[1]._state])
		print("  %-5s hits across, the first player out at tick 100: his PC shows fight %d from tick %d (his fight's KO clock read %.1f at tick %d), says \"%s\"; the other says \"%s\"" % [pname, S0.stage.cur, r.partnerAt, NetLan.PARTNER_AT, r.crossAt, l0._state, r.lans[1]._state])
		_close(r)
		if pname == "lan":   # the same first KO in 2v2 together (hits across and the blows from outside on, the pairs side by side)
			r = _run(pname, true, true, 0, true, true, true, -1, true, [[100, "p1", "p2"]], true, true)
			var T0: SimState = r.lans[0].gameHost.S
			var tg = T0.game if T0.stage.cur == 0 else T0.stage.fights[0].game
			ok(tg.ko != null and not SimCore.ended(T0) and not SimCore.ended(r.lans[1].gameHost.S) and r.lans[0]._state.begins_with("You're out") and r.lans[0].net.session.frame > ticks - 100 and r.lans[0].net.session.desync.is_empty(), "lan, 2v2 together, the first player out: one fight's KO, the match goes on (%s; frames %d)" % [r.lans[0]._state, r.lans[0].net.session.frame])
			_close(r)
		r = _run(pname, true, true, 0, true, true, true, -1, true, [[100, "p1", "p2"], [300, "p3", "p4"]])
		ok(SimCore.ended(r.lans[0].gameHost.S) and SimCore.ended(r.lans[1].gameHost.S), "%s, hits across, both players out: the match is over on both PCs" % pname)
		ok(r.lans[0]._state.begins_with("The match is over") and r.lans[1]._state.begins_with("The match is over"), "%s, hits across, both out: the titles (%s; %s)" % [pname, r.lans[0]._state, r.lans[1]._state])
		ok(r.lans[0].net.session.desync.is_empty() and r.lans[1].net.session.desync.is_empty(), "%s, hits across, both out: no desync" % pname)
		_close(r)
	var saved: int = ticks
	ticks = 1200 + 3600
	for pname in ["lan", "p120"]:
		var r := _run(pname, true, true, 0, false, true, true, -1, true, [], true, false, 600, 3600)
		var a: NetSession = r.lans[0].net.session
		var b: NetSession = r.lans[1].net.session
		var pz: Dictionary = r.pause
		ok(pz.titles.size() == 1 and pz.titles.has("Paused by the other player"), "%s, a 60 s pause: the first PC says so all through it (%s)" % [pname, str(pz.titles)])
		ok(int(pz.sentDuring) > 3000, "%s, a 60 s pause: the paused PC kept sending (%d packets)" % [pname, pz.sentDuring])
		ok(int(pz.frameAfter) - int(pz.frameAt) <= a.maxAhead + 1, "%s, a 60 s pause: the first PC waited, at most its lead past the last input it holds (it moved %d ticks)" % [pname, int(pz.frameAfter) - int(pz.frameAt)])
		ok(a.frame > 1000 and b.frame > 1000 and a.desync.is_empty() and b.desync.is_empty() and a.checksMatched > 10, "%s, a 60 s pause: the match went on after it (frames %d, %d, checks matched %d)" % [pname, a.frame, b.frame, a.checksMatched])
		for k in range(2):
			var pl: Player = r.players[k]
			ok(_pressesIn(r.lans[k].net.session, k).size() == pl.sent and pl.made - pl.sent <= 1, "%s, a 60 s pause: peer %d pressed %d, %d went" % [pname, k, pl.made, pl.sent])
		print("  %-5s a 60 s pause on the second PC: the first said %s, the paused one sent %d packets, the first moved %d ticks; after it frames %d and %d, checks matched %d" % [pname, str(pz.titles), pz.sentDuring, int(pz.frameAfter) - int(pz.frameAt), a.frame, b.frame, a.checksMatched])
		_close(r)
	ticks = saved
	for pname in ["lan", "p120"]:
		var r := _run(pname, true, true, 0, true, true, true, -1, true, [], true, true)
		var a: NetSession = r.lans[0].net.session
		var b: NetSession = r.lans[1].net.session
		ok(a.desync.is_empty() and b.desync.is_empty() and a.checksMatched > 0, "%s, 2v2 together: checkpoints: desync %s %s, matched %d" % [pname, str(not a.desync.is_empty()), str(not b.desync.is_empty()), a.checksMatched])
		for k in range(2):
			var pl: Player = r.players[k]
			ok(_pressesIn(r.lans[k].net.session, k).size() == pl.sent and pl.made - pl.sent <= 1 and pl.sent > 20, "%s, 2v2 together: peer %d pressed %d, %d went" % [pname, k, pl.made, pl.sent])
		if pname == "lan":   # the same presses on p120 meet other moments, as predictions differ: the count there is read, not required
			ok(int(r.outside.get("start", 0)) > 0, "lan, 2v2 together: blows from outside happened (%s)" % str(r.outside))
		print("  %-5s 2v2 together: rollbacks %d, %d, checks matched %d, blows from outside %s" % [pname, a.rollbacks, b.rollbacks, a.checksMatched, str(r.outside)])
		_close(r)
	for pname in ["lan", "p120"]:   # the view, with the second PC hitching (20 frames in every 240: a third of a second) and, on p120, a pause whose rollback re-runs ticks
		var r := _run(pname, true, true, 0, true, true, true, -1, true, [], true, true, -1, 0, {"stallEvery": 240, "stallFor": 20, "pauseEvery": 61 if pname == "p120" else 0, "pauseLen": 12})
		var a: NetSession = r.lans[0].net.session
		var b: NetSession = r.lans[1].net.session
		ok(a.desync.is_empty() and b.desync.is_empty() and a.checksMatched > 0 and int(r.stalled) > 0, "%s, 2v2 together, the second PC hitching: checkpoints match (desync %s %s, matched %d, frames stuck %d)" % [pname, str(not a.desync.is_empty()), str(not b.desync.is_empty()), a.checksMatched, r.stalled])
		ok(r.ownLive[0] == 0 and r.ownLive[1] == 0, "%s, 2v2 together, the second PC hitching%s: each PC shows its own fight before every tick while its player stands (%d and %d frames off it)" % [pname, ", pauses" if pname == "p120" else "", r.ownLive[0], r.ownLive[1]])
		ok(r.lans[0].viewMoves == 0 and r.lans[1].viewMoves == 0 and r.lans[0].ownLiveWrong == 0 and r.lans[1].ownLiveWrong == 0, "%s, 2v2 together, hitching: NetLan never found S moved between ticks, nor ended a tick off its standing player's fight (%d, %d; %d, %d)" % [pname, r.lans[0].viewMoves, r.lans[1].viewMoves, r.lans[0].ownLiveWrong, r.lans[1].ownLiveWrong])
		ok(a.maxDepth <= NetLan.LAN_AHEAD + NetLan.SAVE_EVERY and b.maxDepth <= NetLan.LAN_AHEAD + NetLan.SAVE_EVERY, "%s, the second PC hitching: the deepest rollback stays within the LAN's lead and a save (%d, %d; at most %d)" % [pname, a.maxDepth, b.maxDepth, NetLan.LAN_AHEAD + NetLan.SAVE_EVERY])
		ok(int(r.waitRun) <= NetLan.SYNC_MAX_WAIT, "%s, the second PC hitching: time sync waits at most %d frames in a row (%d)" % [pname, NetLan.SYNC_MAX_WAIT, r.waitRun])
		ok(a.maxAhead == NetLan.aheadFor(float(r.lans[0].net.hs.mine.get("highMs", -1.0))) and a.saveEvery == NetLan.SAVE_EVERY and r.lans[0].net.sync.maxWait == NetLan.SYNC_MAX_WAIT and r.lans[0].net.sync.every == NetLan.SYNC_EVERY, "%s: the LAN's tuning is set (lead %d, saves every %d, waits %d every %d)" % [pname, a.maxAhead, a.saveEvery, r.lans[0].net.sync.maxWait, r.lans[0].net.sync.every])
		print("  %-5s 2v2 together, the second PC stuck %d frames in all, paused %d: off its own fight %d and %d, deepest rollbacks %d and %d, longest wait %d, rollbacks %d and %d" % [pname, r.stalled, r.paused, r.ownLive[0], r.ownLive[1], a.maxDepth, b.maxDepth, r.waitRun, a.rollbacks, b.rollbacks])
		_close(r)
	var logPath: String = OS.get_user_data_dir().path_join("lan_check_log.txt")
	if FileAccess.file_exists(logPath):
		DirAccess.remove_absolute(logPath)
	var lr := _run("p120", true, true, 0, true, true, true, -1, true, [], true, false, -1, 0, {"stallEvery": 240, "stallFor": 20, "log": logPath})
	var logText: String = FileAccess.get_file_as_string(logPath)
	ok(logText.contains("frames: worst ") and logText.contains("over 100 ms") and logText.contains("most re-run in a frame") and logText.contains("view fight 0 (his own)"), "the log line has the frames and the view")
	print("  log: %s" % logText.strip_edges().get_slice("\n", 1).get_slice("; ", 3).left(160))
	_close(lr)
	DirAccess.remove_absolute(logPath)
	for nm in ["SETUP", "SETUP2", "SETUP2X"]:
		var su: Dictionary = {"SETUP": NetLan.SETUP, "SETUP2": NetLan.SETUP2, "SETUP2X": NetLan.SETUP2X}[nm]
		var pr: Array = _setupPower(su)
		ok(pr[0] and is_equal_approx(pr[1], 1.5) and pr[2], "NetLan.%s: both PCs start with the energy model, the dash and the slip's brake on and travel 1.5, and 300 ticks stay in step (on %s, travel %.2f, in step %s)" % [nm, str(pr[0]), pr[1], str(pr[2])])
		print("  NetLan.%s: the energy model, dash and slip on %s, travel %.2f, 300 ticks in step %s" % [nm, str(pr[0]), pr[1], str(pr[2])])
	var keep: int = ticks
	ticks = 240
	var hd := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"hostile": "delay"})
	ok(hd.lans[0].net.session == null and hd.lans[0].net.hs.failed.contains("input wait") and hd.lans[0]._state.begins_with("Couldn't start"), "CD-10, a hello asking for an input wait of 100,000 ticks: no session, the title says why (%s)" % hd.lans[0]._state)
	print("  CD-10 a huge wait asked for: %s" % hd.lans[0]._state)
	_close(hd)
	ticks = 1200
	for mode in ["slot", "flood"]:
		var hr := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"hostile": mode, "hostileFrom": 200, "floodN": 4})
		var ha: NetSession = hr.lans[0].net.session
		var hb: NetSession = hr.lans[1].net.session
		ok(ha != null and hb != null and ha.frame > ticks - 100 and ha.desync.is_empty() and hb.desync.is_empty() and ha.checksMatched > 0, "CD-10, %s: the match went on in step (frames %d, checks matched %d)" % [mode, ha.frame if ha else -1, ha.checksMatched if ha else -1])
		ok(hr.lans[0].net.rejected >= 1 and hr.lans[0].net.rejected >= hr.hostile.bad - 2 * maxi(1, hr.hostile.floodN), "CD-10, %s: every bad packet that arrived was dropped (%d dropped, %d sent, the last frame's still on the way)" % [mode, hr.lans[0].net.rejected, hr.hostile.bad])
		if mode == "slot":
			ok(ha.aiFrom.is_empty() and ha.takeoverRefused == 0, "CD-10, a takeover of slot 200: the host dropped it, so nothing reached the session (%s, refused there %d)" % [str(ha.aiFrom), ha.takeoverRefused])
		else:
			ok(ha.inputs[1].size() < ha.frame + 400, "CD-10, a flood of far-ahead inputs: the first PC holds %d of the second's inputs after %d ticks" % [ha.inputs[1].size(), ha.frame])
		print("  CD-10 %-5s: dropped %d of %d bad packets, frames %d, checks matched %d, the second's inputs held %d" % [mode, hr.lans[0].net.rejected, hr.hostile.bad, ha.frame, ha.checksMatched, ha.inputs[1].size()])
		_close(hr)
	ticks = 1500
	for two in [false, true]:
		var gr := _run("lan", true, true, 0, two, true, true, -1, true, [], true, two, -1, 0, {"goneAt": 600, "dropAfter": 1000.0}.merged({} if two else {"offer": {"seed": NetLan.SEED, "setup": NetLan.SETUP.merged({"horde": false}, true)}}))   # 1v1: a one-on-one by name, so the computer takes the seat
		var g0: NetLan = gr.lans[0]
		var gs: NetSession = g0.net.session
		var gS: SimState = g0.gameHost.S
		var seat = _body(gS, "p3") if two else gS.fighters[1]
		var what: String = "2v2 together" if two else "1v1"
		ok(g0.droppedAt > 400 and gs.frame > ticks - 200 and gs.desync.is_empty(), "CD-10, %s, the second PC gone at frame 600: its seat went to the computer from tick %d and the match went on (frame %d)" % [what, g0.droppedAt, gs.frame])
		ok(seat.ai != null, "CD-10, %s: the computer plays the gone PC's fighter (%s)" % [what, "p3" if two else "p2"])
		if two:
			ok(_body(gS, "p2").ai != null and _body(gS, "p1").ai == null, "CD-10, 2v2 together: the computer's own fighter is unchanged and the first PC's player is still his")
		ok(g0._state.begins_with("The other PC has gone: the computer plays") or g0._state.begins_with("You're out") or g0._state.begins_with("The match is over"), "CD-10, %s: the title says so (%s)" % [what, g0._state])
		ok(int(gr.banners) >= 2 and gr.bannerTexts.has("THE COMPUTER PLAYS ITS FIGHTER") and not gr.bannerTexts.has("YOU PLAY ON ALONE"), "CD-10, %s: the game got banners about it (%d: %s)" % [what, gr.banners, ", ".join(gr.bannerTexts)])
		print("  CD-10 %s, the second PC gone at frame 600: the computer from tick %d, frame %d at the end, banners %d, title \"%s\"" % [what, g0.droppedAt, gs.frame, gr.banners, g0._state])
		_close(gr)
	ticks = keep
	var saveTo: String = OS.get_user_data_dir().path_join("lan_check_saved")
	DirAccess.make_dir_recursive_absolute(saveTo)
	var keepT: int = ticks
	ticks = 1200
	for row in [["lan", false, -1], ["p120", false, -1], ["p120", true, -1], ["p120", true, 600]]:
		var sr := _run(String(row[0]), true, true, 0, bool(row[1]), true, true, -1, true, [], true, bool(row[1]), -1, 0, {"pure": true, "saveDir": saveTo, "goneAt": int(row[2]), "dropAfter": 1000.0})
		var what: String = "%s %s%s" % [String(row[0]), "2v2 together" if bool(row[1]) else "1v1", ", the second PC gone at frame 600" if int(row[2]) >= 0 else ""]
		var sp: Dictionary = _savedPlay(sr, saveTo)
		ok(bool(sp.ok) and int(sp.n) > 5, "a saved match, %s: both PCs' files play back to every checkpoint and the final hash (%d checkpoints, %d with a final, %s)" % [what, sp.n, sp.finals, str(sp.reasons)])
		if int(row[2]) < 0:
			ok(bool(sp.same), "a saved match, %s: the two PCs saved the same inputs and toggles" % what)
		else:
			ok(sr.lans[0].droppedAt > 0 and (sp.toggles as Array).size() >= 1 and int(sp.toggles[0][1]) == 2, "a saved match, %s: the gone PC's seat is a toggle on the sim's slot 2 (%s)" % [what, str(sp.toggles)])
		print("  saved match, %s: %d checkpoints, finals %d, play %s, same %s, toggles %s" % [what, sp.n, sp.finals, str(sp.reasons), str(sp.same), str(sp.toggles)])
		_close(sr)
	ticks = keepT
	var st: Dictionary = _stampRows(saveTo, false)
	ok(bool(st.named), "A-NET-05: both PCs' files name the build once: the file's build is the stamp, the replay's build its id (%s)" % str(st.ids))
	ok(bool(st.names), "A-NET-05: the file names keep the commit's first 8 from the stamp's id (%s)" % str(st.files))
	ok(bool(st.ownOk), "A-NET-05: both PCs' stamped files play back on that build (%s)" % str(st.ownWhy))
	ok(st.foreignWhy == "build" and int(st.foreignAt) == -1 and st.foreignBuild == st.otherId and st.foreignHome == st.id and st.foreignRefusal == "build", "A-NET-05: a LAN save of another build, loaded from disk, is refused as \"build\" before its first tick, with both ids (%s, at %d; build %s, home %s; refusal %s)" % [st.foreignWhy, st.foreignAt, st.foreignBuild, st.foreignHome, st.foreignRefusal])
	ok(st.bareWhy == "build", "A-NET-05: a LAN save with no stamp is refused by a stamped build (%s)" % st.bareWhy)
	ok(bool(st.reportRefuses), "A-NET-05: the desync report's re-run (NetDesync.replayState) refuses the foreign save")
	ok(bool(st.listed), "a network save's replay, its presses listed as the match goes, is the one reading the whole match back gives")
	ok(st.pauseAt == [0, 0, 1, 1],"a network pause's file waits for its card: none in the first two paused frames, one from the third (%s)" % str(st.pauseAt))
	print("  A-NET-05, stamp %s: files %s; own play %s; foreign %s at %d (build %s, home %s); no stamp %s" % [st.id, str(st.files), str(st.ownWhy), st.foreignWhy, st.foreignAt, st.foreignBuild, st.foreignHome, st.bareWhy])
	for together in [false, true]:
		var hr: Dictionary = _hashRows(saveTo, together, false)
		var what: String = "2v2 together" if together else "1v1"
		ok(bool(hr.same) and int(hr.n) > 5, "the saved match's hashes, %s p120: both PCs' replays byte for byte the old path's (%d checkpoints)" % [what, hr.n])
		ok(int(hr.mainNew) == 0 and int(hr.mainOld) >= int(hr.n), "the saved match's hashes, %s p120: none on the game's thread with the fix (%d; the old path ran %d for %d checkpoints, %.1f ms each)" % [what, hr.mainNew, hr.mainOld, hr.n, hr.msOld])
		print("  checkpoint hashes, %s p120: old path %d in the frame for %d checkpoints (%.1f ms each on this machine), the fix 0 in the frame (%d); replays the same %s" % [what, hr.mainOld, hr.n, hr.msOld, hr.mainNew, str(hr.same)])
	var pre: String = NetLan.prefixOf("192.168.1.20")   # documentation examples, no real PC's (Orb's rule: no network address in any file)
	ok(pre == "192.168.1.", "the /24 of an address (%s)" % pre)
	ok(NetEnetTransport.allowed("192.168.1.7", pre) and not NetEnetTransport.allowed("192.168.2.7", pre) and not NetEnetTransport.allowed("192.168.11.7", pre) and not NetEnetTransport.allowed("203.0.113.5", pre), "the filter lets in only the /24 (not another network, not 192.168.11. which shares the prefix's first characters, not the internet)")
	var plain := _run("lan", true, true)
	_statesOf(plain)
	ok(plain.lans[0].net.session.delay == 2, "on a LAN the chooser says 2 (%d)" % plain.lans[0].net.session.delay)
	_close(plain)
	var asked := _run("lan", true, true, 3)
	ok(asked.lans[0].net.session.delay == 3 and asked.lans[1].net.session.delay == 3, "3 asked on one PC holds on both (%d, %d)" % [asked.lans[0].net.session.delay, asked.lans[1].net.session.delay])
	ok(asked.lans[0].net.session.desync.is_empty() and asked.lans[0].net.session.checksMatched > 0, "at a wait of 3 the checkpoints match")
	print("  wait: 2 by the chooser, 3 when one PC asks")
	_close(asked)
	_worldRows()
	_buildRows()
	var os: Array = _outOfStep()
	print("  out of step: found on both PCs %s and %s; reports saved by themselves '%s' and '%s'; marked desync %s" % [os[0], os[1], os[2], os[3], os[4]])
	ok(os[0] and os[1] and os[2] != "" and os[3] != "" and os[4], "out of step: both PCs save a report by themselves, marked desync")
	ok(os[5], "states: out of step on both PCs' net_state, with saved true")
	_offerRows()
	_stateRows()
	_rfRows()
	_discoveryRows()
	_rematchRows()
	_freshRows()
	_helpRows()
	_struggleRow()
	_againRows()
	_takenBackRows()
	_duelRows()
	_drawRows()
	_pileOnRows()
	_farRows()
	_holdSoonerRows()
	_droppedRows()
	print("LAN: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)


func _rfRun(k: int) -> Dictionary:
	var keepT: int = ticks
	ticks = 600
	var r := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"rfOff": [k, 200]})
	ticks = keepT
	return r


## Legal RL-362: no match starts while either PC's Reduce flashing is off; it starts once that PC's game holds it on.
func _rfRows() -> void:
	for k in [1, 0]:
		var r: Dictionary = _rfRun(k)
		var s0: NetSession = r.lans[0].net.session
		var s1: NetSession = r.lans[1].net.session
		var after: bool = s0 != null and s1 != null and s0.checksMatched > 0 and s0.desync.is_empty() and s1.desync.is_empty()
		print("  reduce flashing, the %s's off to frame 200: at frame 199 sessions %s and %s, states %s and %s; then checkpoints matched %d" % ["joiner" if k == 1 else "host",
			r.rf[0] if r.rf.size() > 3 else "?", r.rf[1] if r.rf.size() > 3 else "?", r.rf[2] if r.rf.size() > 3 else "?", r.rf[3] if r.rf.size() > 3 else "?", s0.checksMatched if s0 != null else -1])
		ok(r.rf.size() > 3 and not bool(r.rf[0]) and not bool(r.rf[1]) and after,
			"reduce flashing: with the %s's off, no match starts on either PC; once on, it starts and agrees (RL-362)" % ("joiner" if k == 1 else "host"))
		_close(r)


## A setup's energy model on two PCs: [on, travel, in step]. Each PC starts its match from the setup and plays 300 ticks of the computer against the
## computer; in step means the two SimHashes agree after (the same seed, the same setup), as two PCs' do.
func _setupPower(su: Dictionary) -> Array:
	var ai: Dictionary = {"p1": true, "p2": true, "p3": true, "p4": true} if su.has("fights") else {"p1": true, "p2": true}
	var hs: Array = []
	var on: bool = true
	var trav: float = -1.0
	for k in range(2):
		var S: SimState = SimCore.createSim()
		SimCore.newMatch(S, NetLan.SEED, ai, su)
		on = on and S.powerOn and (S.get("dashOn") == null or bool(S.get("dashOn")))   # the dash too, once the sim has it (Simulation's power-dash)
		on = on and S.get("slipOn") == true   # and the slip's brake (Simulation's dash-slip; the setup's "slip"): this row needs it
		trav = S.powerTravel
		for t in range(300):
			SimCore.step(S, null)
		hs.append(SimHash.stateHash(S).gameplay)
		SimCore.dispose(S)
	return [on, trav, hs[0] == hs[1]]


## A-NET-05 on a stamped build: a 1v1 on lan to 600 ticks, both PCs save with the kit's stamp standing in for build_info.json (NetLan.stampFor, and
## SimReplay's id set to it), each file is read back from disk; one is written back with another build's id ("foreign") and loaded again, and one
## with no stamp. blind (the control): SimReplay.blindBuild, the build check left out. Leaves the stamp, the id and the switch as they were.
func _stampRows(dir: String, blind: bool) -> Dictionary:
	var stamp := {"commit": "6a30b4c", "date": "2026-11-09T14:31:07-08:00", "stack": 1, "lan": true, "built": "2026-11-14T20:15:00.000Z", "id": "6a30b4c9-6627cb9d"}
	var other: String = "6eec6a75-62e1fea3"
	var keepT: int = ticks
	ticks = 600
	NetLan.stampFor = stamp
	SimReplay._bid = String(stamp.id)
	SimReplay.blindBuild = blind
	var out := {"id": stamp.id, "otherId": other, "ticks": 0, "named": true, "names": true, "ownOk": true, "ownWhy": [], "ids": [], "files": [],
		"foreignWhy": "", "foreignAt": -2, "foreignBuild": "", "foreignHome": "", "foreignRefusal": "", "foreignOk": false, "foreignTo": -1, "bareWhy": "", "reportRefuses": false, "pauseAt": [], "listed": true}
	var r := _run("lan", true, true, 0, false, true, true, -1, true, [], false, false, -1, 0, {"pure": true, "saveDir": dir})
	var docs: Array = []
	for k in range(2):
		var fn: String = r.lans[k].save("test")
		MatchRecorder.flush()
		out.files.append(fn)
		var d= JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(fn))) if fn != "" else null
		if not (d is Dictionary) or not (d.get("replay") is Dictionary):
			out.named = false
			out.ownOk = false
			continue
		docs.append(d)
		# The file's replay (header made once, presses listed as the ticks became final) is the one reading the whole match back gives.
		var l: NetLan = r.lans[k]
		var all: Dictionary = JSON.parse_string(JSON.stringify(NetDesync.replayOf(l.net.session, {"seed": l.seed, "setup": l.gameHost.setup_used, "ai": l.ai()}, l.net.session.finalTo)))
		var own: Dictionary = (d.replay as Dictionary).duplicate()
		for key in ["checkpoints", "final"]:   # (the save adds these two itself)
			all.erase(key)
			own.erase(key)
		out.listed = out.listed and not (all.inputs as Array).is_empty() and JSON.stringify(all) == JSON.stringify(own)
		out.ids.append([String((d.build as Dictionary).get("id", "")), String(d.replay.get("build", ""))])
		var b: Dictionary = d.build
		out.named = out.named and String(b.get("id", "")) == String(stamp.id) and String(b.get("commit", "")) == String(stamp.commit) and b.get("lan") == true and String(d.replay.get("build", "")) == String(stamp.id)
		out.names = out.names and fn.begins_with("lan-6a30b4c9-%s-" % ("main" if k == 0 else "old"))
		var res: Dictionary = SimReplay.play(d.replay)
		out.ownWhy.append(String(res.reason))
		out.ownOk = out.ownOk and bool(res.ok)
		out.ticks = int(d.replay.ticks)
	if not docs.is_empty():
		var f: Dictionary = docs[0].duplicate(true)
		f.replay.build = other
		var ffn: String = "lan-6eec6a75-main-foreign-test.json"
		var fh := FileAccess.open(dir.path_join(ffn), FileAccess.WRITE)
		fh.store_string(JSON.stringify(f))
		fh.close()
		var back = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(ffn)))
		DirAccess.remove_absolute(dir.path_join(ffn))
		var fr: Dictionary = SimReplay.play(back.replay)
		out.foreignWhy = String(fr.reason)
		out.foreignAt = int(fr.firstBadTick)
		out.foreignBuild = String(fr.get("build", ""))
		out.foreignHome = String(fr.get("home", ""))
		out.foreignOk = bool(fr.ok)
		out.foreignTo = int(back.replay.ticks) if bool(fr.ok) else int(fr.firstBadTick)
		out.foreignRefusal = SimReplay.refusal(back.replay)
		var rs := NetDesync.replayState(back.replay, 60)
		out.reportRefuses = rs == null
		if rs != null:
			SimCore.dispose(rs)
		var bare: Dictionary = docs[0].duplicate(true)
		bare.replay.erase("build")
		out.bareWhy = String(SimReplay.play(bare.replay).reason)
	# The pause file waits for the card: nothing in the first two paused frames, one file from the third.
	var l0: NetLan = r.lans[0]
	l0._pauseSaved = false
	l0._pauseFrames = 0
	var had: int = l0.saves.size()
	var at: Array = []
	for i in range(4):
		l0.idle()
		at.append(l0.saves.size() - had)
	MatchRecorder.flush()
	for i in range(had, l0.saves.size()):
		DirAccess.remove_absolute(dir.path_join(String(l0.saves[i])))
	out.pauseAt = at
	for fn in out.files:
		if String(fn) != "":
			DirAccess.remove_absolute(dir.path_join(String(fn)))
	_close(r)
	SimReplay.blindBuild = false
	SimReplay._bid = null
	NetLan.stampFor = {}
	ticks = keepT
	return out


## The saved match's checkpoint hashes, the old path against the fix: the same p120 match (1v1, or 2v2 together) played twice to 1200 ticks, first
## with NetSession.hashOld (every run, in the frame), then as shipped (once, on a worker thread), or with hashLive (the control); both PCs save each
## time, and their replays are compared as text. Returns {same, n: checkpoints, mainOld, mainNew: hashes on the game's thread, msOld}.
func _hashRows(dir: String, together: bool, live: bool) -> Dictionary:
	var keepT: int = ticks
	ticks = 1200
	var texts: Array = []
	var out := {"same": true, "n": 0, "mainOld": 0, "mainNew": 0, "msOld": 0.0}
	for run in range(2):
		NetSession.hashOld = run == 0
		NetSession.hashLive = run == 1 and live
		var r := _run("p120", true, true, 0, together, true, true, -1, true, [], true, together, -1, 0, {"pure": true, "saveDir": dir, "goneAt": -1, "dropAfter": 1000.0})
		var mine: Array = []
		var main: int = 0
		var us: int = 0
		for k in range(2):
			var fn: String = r.lans[k].save("test")
			MatchRecorder.flush()
			var d =JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(fn))) if fn != "" else null
			DirAccess.remove_absolute(dir.path_join(fn))
			mine.append(JSON.stringify(d.replay) if d is Dictionary else "")
			if d is Dictionary:
				out.n = maxi(int(out.n), (d.replay.checkpoints as Array).size())
			main += r.lans[k].net.session.hashesMain
			us += r.lans[k].net.session.hashUsMain
		_close(r)
		texts.append(mine)
		if run == 0:
			out.mainOld = main
			out.msOld = us / 1000.0 / maxf(1.0, float(main))
		else:
			out.mainNew = main
	NetSession.hashOld = false
	NetSession.hashLive = false
	ticks = keepT
	for k in range(2):
		out.same = out.same and texts[0][k] != "" and texts[0][k] == texts[1][k]
	return out


## Both PCs save; each file is read back and played through SimReplay.play. mutate (tests): (doc) -> void, applied to each doc before it
## plays. Returns {ok: every file played back to its checkpoints and final, same: the two replays' inputs and toggles alike, n: checkpoints,
## finals: how many carried a final hash, reasons: SimReplay.play's reasons, toggles: the first file's toggles, files: the names}.
func _savedPlay(r: Dictionary, dir: String, mutate: Callable = Callable()) -> Dictionary:
	var docs: Array = []
	var files: Array = []
	for k in range(2):
		var fn: String = r.lans[k].save("test")
		MatchRecorder.flush()
		files.append(fn)
		var j= JSON.parse_string(FileAccess.get_file_as_string(dir.path_join(fn))) if fn != "" else null
		docs.append(j)
	var out := {"ok": true, "same": true, "n": 0, "finals": 0, "reasons": [], "toggles": [], "files": files}
	for d in docs:
		if not (d is Dictionary) or not (d.get("replay") is Dictionary) or String(d.get("kind", "")) != "orb-lan-match":
			out.ok = false
			out.reasons.append("no file")
			continue
		if mutate.is_valid():
			mutate.call(d)
		var rp: Dictionary = d.replay
		var res: Dictionary = SimReplay.play(rp)
		out.reasons.append(String(res.reason))
		out.n = maxi(int(out.n), (rp.checkpoints as Array).size())
		if String(rp.final) != "":
			out.finals = int(out.finals) + 1
		if not bool(res.ok) or (rp.checkpoints as Array).is_empty():
			out.ok = false
	if docs.size() == 2 and docs[0] is Dictionary and docs[1] is Dictionary:
		var a: Dictionary = docs[0].replay
		var b: Dictionary = docs[1].replay
		var n: int = mini(int(a.ticks), int(b.ticks))
		out.same = JSON.stringify((a.inputs as Array).filter(func(e): return int(e[0]) < n)) == JSON.stringify((b.inputs as Array).filter(func(e): return int(e[0]) < n)) and JSON.stringify(a.toggles) == JSON.stringify(b.toggles)
		out.toggles = a.toggles
	for fn in files:
		if fn != "":
			DirAccess.remove_absolute(dir.path_join(fn))
	return out


## A Pile-On for two with Orb's trial switches on (the caller turns them on): the host offers NetTrial.pileOnSetup() at PILE_ON_SEED, with the
## keys of `su` over it (PILE_ON_NO_JUGGLE), the joiner adopts it, the bots play both seats, `frames` frames. No scripted hit-stops (pure): the
## match as it plays. A report it saves goes in the run's own data folder.
func _pileOnRun(pname: String, more: Dictionary = {}, frames: int = PILE_ON_FRAMES, su: Dictionary = {}, sd: int = PILE_ON_SEED) -> Dictionary:
	var keepT: int = ticks
	ticks = frames
	var setup: Dictionary = NetTrial.pileOnSetup()
	setup.merge(su, true)
	var o: Dictionary = {"offer": {"seed": sd, "setup": setup}, "bots": sd, "pure": true, "tally": {}, "flights": [NetTrial.Flights.new(), NetTrial.Flights.new()],
		"saveDir": OS.get_user_data_dir().path_join("lan_check_pileon")}
	o.merge(more, true)
	var r := _run(pname, true, true, 0, false, true, true, -1, true, [], true, false, -1, 0, o)
	ticks = keepT
	r["tally"] = o.tally
	r["flights"] = o.flights
	return r


## The full SimHash at the checkpoints both PCs hold: [the same, not].
static func _fullHashes(sa: NetSession, sb: NetSession) -> Array:
	var same: int = 0
	var diff: int = 0
	if sa == null or sb == null:
		return [0, 0]
	sa.hashesDone()
	sb.hashesDone()
	var hb: Dictionary = {}
	for c in sb.hashFinal:
		hb[int(c[0])] = String(c[1])
	for c in sa.hashFinal:
		if hb.has(int(c[0])):
			if hb[int(c[0])] == String(c[1]):
				same += 1
			else:
				diff += 1
	return [same, diff]


## The friend gone from a Pile-On (the EP, 27 December): the director empties their seat and their fighter leaves the field (sim/director/horde.gd _seats), so no computer
## plays it. The run goes on for the one left, nothing fails, and the title, the log and the banner say they play on alone.
func _pileOnGone() -> void:
	var logAt: String = OS.get_user_data_dir().path_join("lan_check_alone.log")
	DirAccess.remove_absolute(logAt)
	var seen: Dictionary = {}
	var look := func(lans, _p) -> void:
		var S: SimState = lans[0].gameHost.S
		seen.merge({"title": lans[0]._state, "ended": SimCore.ended(S), "left": S.fighters[1].out, "here": not S.fighters[0].out}, true)
	var r := _pileOnRun("lan", {"goneAt": 600, "dropAfter": 1000.0, "log": logAt, "at": {800: look}}, 1200)
	var a: NetLan = r.lans[0]
	var sess: NetSession = a.net.session
	var f: int = sess.frame if sess != null else -1
	ok(a.droppedAt > 400 and f > 1100 and sess.desync.is_empty() and a.failed == "" and a.net.hs.failed == "", "Pile-On, the second PC gone at frame 600: no error, and the match went on (gone from tick %d, frame %d at the end)" % [a.droppedAt, f])
	ok(not seen.is_empty() and not seen.ended and seen.left and seen.here, "Pile-On, the second PC gone: their fighter left the field, yours is on it, and the run is still going (%s)" % str(seen))
	ok(seen.get("title", "") == "The other PC has gone: you play on alone", "Pile-On, the second PC gone: the title says so (%s)" % seen.get("title", ""))
	ok(r.bannerTexts.has("THE OTHER PC HAS GONE") and r.bannerTexts.has("YOU PLAY ON ALONE") and not r.bannerTexts.has("THE COMPUTER PLAYS ITS FIGHTER"), "Pile-On, the second PC gone: the banners say so (%s)" % ", ".join(r.bannerTexts))
	var said: String = FileAccess.get_file_as_string(logAt)
	ok(said.contains("the other PC has gone: you play on alone from tick %d" % a.droppedAt) and not said.contains("the computer plays"), "Pile-On, the second PC gone: the log says so")
	_close(r)


## Pile-On for two with Orb's trial switches, on lan and p120 (the header says what passes).
func _pileOnRows() -> void:
	var why: String = NetTrial.apply(true, true)
	ok(why == "", "Pile-On trial: every trial switch turns on (%s)" % why)
	NetBot.trial = true
	NetBot.brawler = true
	print("  Pile-On " + NetTrial.line(true))
	for run in [["lan", {}], ["p120", {}], ["lan", PILE_ON_NO_JUGGLE]]:
		var su: Dictionary = run[1]
		var pname: String = run[0] + (" (the juggle off by the setup)" if su.has("juggle") else "")
		var r := _pileOnRun(run[0], {}, PILE_ON_FRAMES, su)
		var sd: int = PILE_ON_SEED
		while su.has("juggle"):   # the juggle off: a roof send is rare, so up to eight seeds, the first that has everything
			print("      %s: seed %d gave %d roofs, %d roofHits" % [pname, sd, int(r.tally.get("roofs", 0)), int(r.tally.get("roofHits", 0))])
			if NetTrial.missing(r.tally, true).is_empty() or sd >= PILE_ON_SEED + 7:
				break
			sd += 1
			r = _pileOnRun(run[0], {}, PILE_ON_FRAMES, su, sd)
		var a: NetLan = r.lans[0]
		var b: NetLan = r.lans[1]
		var sa: NetSession = a.net.session
		var sb: NetSession = b.net.session
		var Sa: SimState = a.gameHost.S
		var Sb: SimState = b.gameHost.S
		var hz: Array = _fullHashes(sa, sb)
		var fa: int = sa.frame if sa != null else -1
		var fb: int = sb.frame if sb != null else -1
		ok(sa != null and sb != null and b.net.hs.adopted and b.net.hs.matchKey == a.net.hs.matchKey and Sa.hordeOn and Sb.hordeOn and Sa.fighters[0].ai == null and Sa.fighters[1].ai == null and Sb.fighters[1].ai == null,
			"%s, Pile-On trial: the joiner built the host's Pile-On (its match key), both seats people (horde %s and %s)" % [pname, Sa.hordeOn, Sb.hordeOn])
		ok(mini(fa, fb) >= 1200, "%s, Pile-On trial: both PCs played at least 1,200 ticks (%d and %d)" % [pname, fa, fb])
		var jug: bool = not su.has("juggle")   # Orb's state has it on
		ok(Sa.jugOn == jug and Sb.jugOn == jug, "%s, Pile-On trial: both PCs' matches have the juggle %s (%s and %s)" % [pname, "on" if jug else "off", Sa.jugOn, Sb.jugOn])
		ok(sa != null and sb != null and sa.desync.is_empty() and sb.desync.is_empty() and sa.checksMatched >= 15 and hz[0] >= 15 and hz[1] == 0,
			"%s, Pile-On trial: the PCs agree (digests matched at %d checkpoints; the full SimHash the same at %d, not at %d)" % [pname, sa.checksMatched if sa != null else -1, hz[0], hz[1]])
		if run[0] == "lan":   # p120's predictions hold some presses back past a frozen tick, so its events are read, not required
			var miss: Array = NetTrial.missing(r.tally, true).filter(func(k): return not (jug and PILE_ON_JUGGLE_RARE.has(k)))
			ok(miss.is_empty(), "%s, Pile-On trial: every kind of NetTrial.NEEDS_PILE_ON happened%s (none of %s)" % [pname, " but %s" % ", ".join(PILE_ON_JUGGLE_RARE) if jug else "", ", ".join(miss)])
		else:
			ok(r.flights[0].crossed + r.flights[1].crossed >= 1, "%s, Pile-On trial: a flying body crossed a rollback (%d and %d rollbacks, none through a flight)" % [pname, r.flights[0].rollbacks, r.flights[1].rollbacks])
			ok(r.flights[0].eased + r.flights[1].eased >= 1, "%s, Pile-On trial: a rollback restored a body in its eased entrance (%d and %d rollbacks, none in one)" % [pname, r.flights[0].rollbacks, r.flights[1].rollbacks])
			print("  %-5s Pile-On trial: %d and %d rollbacks restored a body in its eased entrance" % [pname, r.flights[0].eased, r.flights[1].eased])
		print("  %s Pile-On trial: ticks %d and %d, wave %d, felled %d, digests matched %d, full SimHash %d the same and %d not, rollbacks %d and %d, a flying body through %d and %d of them; %s" % [pname, fa, fb,
			Sa.horde.wave if Sa.hordeOn else -1, Sa.horde.felled if Sa.hordeOn else -1, sa.checksMatched if sa != null else -1, hz[0], hz[1], sa.rollbacks if sa != null else -1, sb.rollbacks if sb != null else -1, r.flights[0].crossed, r.flights[1].crossed,
			NetTrial.summary(r.tally, true).trim_prefix("trial events in the straight runs: ")])
		_close(r)
	_pileOnGone()
	for row in _buildSwitches() + _hashOnly():
		var r := _pileOnRun("lan", {"differ": {"pc": 1, "off": row[1], "on": row[2]}}, PILE_ON_BREAK_FROM)
		var ha: NetHandshake = r.lans[0].net.hs
		var hb: NetHandshake = r.lans[1].net.hs
		ok(r.lans[0].net.session == null and r.lans[1].net.session == null and "files" in [ha.failReason, hb.failReason],
			"lan, Pile-On trial: a PC whose build has %s off is refused at the hello, on the files card, and no match starts ('%s' and '%s')" % [row[0], ha.failReason, hb.failReason])
		print("  lan   Pile-On trial, %s off on the second PC from the start: no match; the first PC says '%s' (%s), the second '%s' (%s)" % [row[0], ha.failed.left(60), ha.failReason, hb.failed.left(60), hb.failReason])
		_close(r)
	NetBot.trial = false
	NetBot.brawler = false
	NetTrial.apply(false, true)


## The Pile-On trial switches a build carries in its data hash: [name, off, on, and off and on for a match already running, the setup keys the
## control plays that with]. The fall flight is copied into each match as it starts, so a running one is turned off at the fall (DirHorde.noCarryForTests:
## a felled body stays in its place), with the juggle off: the carry at a juggle's break doesn't read the lever.
static func _buildSwitches() -> Array:
	var roof: Array = [func() -> void: WorldBrunt.setRoof(false), func() -> void: WorldBrunt.setRoof(true)]
	var land: Array = [func() -> void: WorldBrunt.setPackLand(false), func() -> void: WorldBrunt.setPackLand(true)]
	return [
		["the roof send", roof[0], roof[1], roof[0], roof[1], {}],
		["the pack landing", land[0], land[1], land[0], land[1], {}],
		["the fall flight", func() -> void: NetTrial.fallFlight(false), func() -> void: NetTrial.fallFlight(true),
			func() -> void: DirHorde.noCarryForTests = true, func() -> void: DirHorde.noCarryForTests = false, PILE_ON_NO_JUGGLE]]


## The far flat out over the link (Encounter's DirHorde.circlePush, data/fight/horde.json play.farFlatOut): the Pile-On trial with the bots flying flat out away
## from the pack twice (FAR_ROAM), on lan and p120. Both PCs agree at every checkpoint, and a circling body was beyond play.farBh, so the switch acted.
func _farRows() -> void:
	NetTrial.apply(true, true)
	NetBot.trial = true
	NetBot.brawler = true
	NetBot.roam = FAR_ROAM
	for pname in ["lan", "p120"]:
		var r := _pileOnRun(pname, {}, FAR_FRAMES)
		var sa: NetSession = r.lans[0].net.session
		var sb: NetSession = r.lans[1].net.session
		var hz: Array = _fullHashes(sa, sb)
		var far: int = int(r.tally.get("far", 0))
		print("  %s far flat out: ticks %d and %d, digests matched %d, full SimHash %d the same and %d not, rollbacks %d and %d; %d ticks of a body circling beyond farBh" % [pname, sa.frame if sa != null else -1, sb.frame if sb != null else -1,
			sa.checksMatched if sa != null else -1, hz[0], hz[1], sa.rollbacks if sa != null else -1, sb.rollbacks if sb != null else -1, far])
		ok(sa != null and sb != null and sa.desync.is_empty() and sb.desync.is_empty() and sa.checksMatched >= 15 and hz[0] >= 15 and hz[1] == 0 and far > 0,
			"%s, far flat out: the bots fly off and the pack follows flat out; both PCs agree at every checkpoint, the digest and the full SimHash (%d ticks beyond farBh)" % [pname, far])
		_close(r)
	NetBot.roam = []
	NetBot.trial = false
	NetBot.brawler = false
	NetTrial.apply(false, true)


## The eased entrance's ticks as the data file holds them (the switch is on in main and no longer a trial row).
static func _easeTicks() -> int:
	return int(JSON.parse_string(FileAccess.get_file_as_string("res://data/fight/horde.json")).play.entryEaseTicks)


## The Pile-On trial switches in data/fight/horde.json alone, whose build difference the hello must refuse: [name, off, on]. The far flat out and the eased
## entrance (at 0, and back at Tools' row's value); their rows in _pileOnControl turn them off in a running match.
static func _hashOnly() -> Array:
	return [["the far flat out", func() -> void: NetTrial.farFlatOut(false), func() -> void: NetTrial.farFlatOut(true)],
		["the eased entrance", func() -> void: NetTrial.entryEase(0), func() -> void: NetTrial.entryEase(_easeTicks())]]


## The Pile-On rows' negative control: a trial switch off on the second PC alone must put the PCs out of step, the kept target (read only
## in a Pile-On), the ballistic shots (a trial row of every match), then _buildSwitches' (Pile-On only too), off from PILE_ON_BREAK_FROM. No
## report saved (the out-of-step save has its own rows).
func _pileOnControl() -> void:
	NetTrial.apply(true, true)
	NetBot.trial = true
	NetBot.brawler = true
	NetLan.desyncSaves = false
	var rows: Array = [   # [name, off, on, from, the bots' flights away, the setup keys]
		["the kept target", func() -> void: DirInterrupt.data().target.enabled = false, func() -> void: DirInterrupt.data().target.enabled = true, 0, [], {}],
		["the ballistic shots", func() -> void: SimShots.ballisticOverride = 0, func() -> void: SimShots.ballisticOverride = 1, 0, [], {}]]
	for row in _buildSwitches():
		rows.append([row[0], row[3], row[4], PILE_ON_BREAK_FROM, [], row[5]])
	rows.append(["the far flat out", func() -> void: SimHorde.data().play["farFlatOut"] = false, func() -> void: SimHorde.data().play["farFlatOut"] = true, PILE_ON_BREAK_FROM, FAR_ROAM, {}])
	rows.append(["the eased entrance", func() -> void: SimHorde.data().play["entryEaseTicks"] = 0.0, func() -> void: SimHorde.data().play["entryEaseTicks"] = float(_easeTicks()), PILE_ON_BREAK_FROM, [], {}])
	for row in rows:
		NetBot.roam = row[4]
		var r := _pileOnRun("lan", {"differ": {"pc": 1, "off": row[1], "on": row[2], "from": row[3]}}, FAR_CONTROL_FRAMES if not row[4].is_empty() else PILE_ON_FRAMES if row[0] == "the pack landing" else PILE_ON_CONTROL_FRAMES, row[5])   # the pack landing: the row's whole match (on the new ground its first 360 frames hold one felled landing)
		NetBot.roam = []
		var sa: NetSession = r.lans[0].net.session
		var sb: NetSession = r.lans[1].net.session
		var hz: Array = _fullHashes(sa, sb)
		var at: Array = [int(sa.desync.get("tick", -1)) if sa != null else -1, int(sb.desync.get("tick", -1)) if sb != null else -1]
		print("control, Pile-On trial%s with %s off on the second PC alone: out of step found at ticks %d and %d (-1: not found); full SimHash %d the same, %d not; the first PC's %s" % [" (the juggle off by the setup)" if row[5].has("juggle") else "", row[0], at[0], at[1], hz[0], hz[1],
			NetTrial.summary(r.tally, true).trim_prefix("trial events in the straight runs: ")])
		ok(sa != null and sb != null and (at[0] >= 0 or at[1] >= 0 or hz[1] > 0), "with %s off on one PC, the Pile-On trial row must find the PCs out of step" % row[0])
		_close(r)
	NetLan.desyncSaves = true
	NetBot.trial = false
	NetBot.brawler = false
	NetTrial.apply(false, true)


## Holding sooner (data/net/lan.json holdSooner; NetLan.aheadFor): off, every line guesses NetLan.LAN_AHEAD ticks; on, a near line nearAhead and a far one
## LAN_AHEAD, and with the second PC hitching (183 ms every 2 s) the checkpoints still match.
func _holdSoonerRows() -> void:
	var d: Dictionary = NetLan.holdSooner()
	var near: int = int(d.get("nearAhead", -1))
	var edge: float = float(d.get("nearRttMs", -1.0))
	var far: int = NetLan.LAN_AHEAD
	NetLan.holdForce = 0
	ok(NetLan.aheadFor(1.0) == far, "hold sooner off: a near line guesses %d as ever (%d)" % [far, NetLan.aheadFor(1.0)])
	NetLan.holdForce = 1
	var got: Array = [NetLan.aheadFor(1.0), NetLan.aheadFor(edge), NetLan.aheadFor(edge + 1.0), NetLan.aheadFor(-1.0)]
	ok(near >= 1 and near < far and got == [near, near, far, far], "hold sooner on: %d up to %.0f ms, %d past it or with nothing measured (%s)" % [near, edge, far, str(got)])
	for row in [[0, "lan", far], [1, "lan", near], [1, "p40", near], [1, "p200", far]]:
		NetLan.holdForce = row[0]
		var r := _run(row[1], true, true, 0, false, true, true, -1, true, [], true, false, -1, 0, {"stallEvery": 120, "stallFor": 11})
		var a: NetSession = r.lans[0].net.session
		var b: NetSession = r.lans[1].net.session
		var state: String = "on" if row[0] == 1 else "off"
		ok(a.maxAhead == row[2] and b.maxAhead == row[2], "hold sooner %s, %s: both PCs may guess %d ticks (%d, %d)" % [state, row[1], row[2], a.maxAhead, b.maxAhead])
		ok(a.desync.is_empty() and b.desync.is_empty() and a.checksMatched > 0 and a.maxDepth <= row[2] + NetLan.SAVE_EVERY and b.maxDepth <= row[2] + NetLan.SAVE_EVERY, "hold sooner %s, %s, hitching: checkpoints match (%d), deepest re-run %d and %d" % [state, row[1], a.checksMatched, a.maxDepth, b.maxDepth])
		print("  hold sooner %s, %s: measured %.0f and %.0f ms, limit %d and %d, deepest %d and %d, ticks again %d, held at the limit %d" % [state, row[1], float(r.lans[0].net.hs.mine.get("highMs", -1.0)), float(r.lans[1].net.hs.mine.get("highMs", -1.0)), a.maxAhead, b.maxAhead, a.maxDepth, b.maxDepth, a.resimTicks, a.stalls])
		_close(r)
	NetLan.holdForce = -1

## A dropped link leaves nothing behind (28 December). This check's own per-tick hook holds the link, as any hook that reads it would: whatever the link held of its session then kept both,
## and the match's state, after the link was let go (about 12,000 objects and 50 MB a link).
func _droppedRows() -> void:
	for two in [false, true]:
		var held: Dictionary = _droppedLink(two)
		var kept: Array = held.keys().filter(func(what) -> bool: return (held[what] as WeakRef).get_ref() != null)
		ok(kept.is_empty(), "%s: after its link is dropped, each PC's link, session and match state are gone (still alive: %s)" % ["2v2" if two else "1v1 with a Play again", str(kept)])


## One link (a one-on-one: a K.O. and Play again, so two matches), dropped: weak references to what must not stay.
func _droppedLink(two: bool) -> Dictionary:
	var opts: Dictionary = {} if two else {"koAt": 100, "koOver": 2, "again": [400, 440]}
	var r := _run("lan", true, true, 0, two, true, true, -1, true, [], true, two, -1, 0, opts)
	var held: Dictionary = {}
	for k in range(2):
		held["link %d" % k] = weakref(r.lans[k])
		held["session %d" % k] = weakref(r.lans[k].net.session)
		held["state %d" % k] = weakref(r.lans[k].gameHost.S)
	_close(r)
	return held
