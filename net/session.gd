class_name NetSession
extends RefCounted
## One peer's rollback session over the deterministic sim (docs/net/rollback.md). No transport: the host hands it the
## local intent each frame and every remote input as it arrives (net/loopback.gd is the test host), and sends what
## localSince() returns.
##
## The model, per frame:
##   - the local intent is for tick frame + delay (input delay); ticks below `delay` are neutral for every slot, so both
##     peers start with the same confirmed inputs;
##   - a tick runs with each slot's confirmed input, or a prediction where none has arrived: the slot's last confirmed
##     input with its edge fields cleared (a held stick or guard carries on, a press does not repeat);
##   - before a tick that uses a prediction, the state is saved (NetSnapshot), at most one save every `saveEvery` ticks;
##   - an input that arrives for a tick already run, and differs from what that tick used, rolls the state back to the
##     newest save at or before it and runs every tick again up to the present (re-simulation);
##   - a tick whose inputs are all confirmed, after ticks that all were, is final: onConfirmed reports it.
## The intent's second word (SimIntent.pack2, switches.rightStick; rollback.md section 14) goes beside the first, tick for tick: 0 for a tick
## without one, so a match that never uses it holds nothing more and sends what it always sent. A prediction keeps a strike being held and drops the
## word's edges, as it does for the first word.
## The AI's takeover (docs/net/rollback.md section 13): a slot can be handed to the sim's own AI from an agreed tick T
## (takeover). Before tick T, on its first run and on every re-run, the session calls SimCore.toggleAI for the slot (the
## switch newMatch's ai flags set, and the replay format's toggle); from T on the slot needs no input (its input is
## neutral and confirmed). A takeover is proposed at least the input delay ahead (proposeTakeover: T = frame + delay, the
## first tick whose input the proposer has not sent), carried in every packet and idempotent, and the earliest T wins;
## one that arrives for a tick already run rolls back to it, exactly as a late input does. dropSlot is the same when the
## slot's peer is gone: its missing inputs below T become the ones the ticks ran with.
## The session reads no clock (the determinism lint's rule for sim code holds here too); a profiling host sets `clock`.

const KEEP_CAP: int = 600    # finalKept holds at most this many ticks (10 s) for a game that takes none
const NEUTRAL: int = 127 | (127 << 8)   # SimIntent.pack of a cleared intent: the stick centred, every flag off
## The edge fields of a packed intent (SimIntent.pack's layout): upgrade, special, guardPress, dodge, powerPress, powerTap,
## light, heavy, sig, context, transform, the legacy pressed stance, escape and waited. A prediction clears them.
const EDGE_MASK: int = (3 << 18) | (7 << 20) | (1 << 24) | (1 << 25) | (1 << 28) | (1 << 29) | (1 << 30) | (1 << 31) | (1 << 32) | (1 << 33) | (1 << 34) | (7 << 35) | (1 << 42) | (15 << 43)
## The second word's held fields (SimIntent.pack2's layout): rsHeld, rsDir, rsLevel, rsMask, rsAim. A prediction keeps them while rsHeld is on; once it is off the
## word was a throw's or a cancel's last tick, and the next is 0 (the layout writes nothing of it with no strike active).
const WORD_HELD: int = 1 | (7 << 4) | (3 << 7) | (15 << 9) | (31 << 13)
## LT held (dodgeHeld, bit 26): a held state like the first word's held fields, so a prediction keeps it with or without a strike (a player who holds LT keeps holding it).
const WORD_DODGE_HELD: int = 1 << 26
## The second word's auto-target level (SimIntent.targetManual, bit 30; Controls' stick clicks): a player's setting, so it is held over a predicted tick like LT, never dropped.
const WORD_TARGET_MANUAL: int = 1 << 30
const NEVER: int = 0x3FFFFFFF   # a slot's contig once the AI plays it: it needs no more inputs (contig is 32-bit)

var S: SimState
var players: int = 2
var slotOf: Array = []        # a match of two fights with a player in each (docs/net/two-v-two-lan.md): the sim's slot each player here starts in, as [0, 2]; the other slots are the sim's AI. A player's inputs follow his body when a trade moves it (slotNow). Empty: the players are the first slots
var followBodies: bool = true # tests only: off for the negative control (inputs stay with the slot a trade has given to someone else)
var local: int = 0
var delay: int = 2            # input delay, ticks
var saveEvery: int = 1        # at most one snapshot every this many ticks (1: before every predicted tick)
var maxAhead: int = 20        # ticks the session may run past the confirmed frontier before it waits
## Cue kinds that a re-run may still hand to the game (NetLan sets it from data/net/lan.json's lateWarnings); empty: none.
var lateCues: Array = []
var _givenCues: Array = []    # [tick, fight, kind, actor, text, source, pass] of those cues already given to the game
var _latePass: int = 1        # which run over past ticks this is: each given cue answers for one of its events in each
var _lateAt: int = -1         # the last tick re-run in it
var _passFrom: int = 0        # its first: a cue given for an earlier tick is not run again, so it answers for nothing
var _heldCues: Array = []     # [fight, event] a re-run found that was never given: the next new tick carries it
const LATE_NEAR: int = 8      # a cue alike in fight, kind, actor, text and source, this near in ticks, may be the one given
var presentOut: bool = false  # a game is drawing this session: it drains each new tick's feed and fx itself (NetLan)
var verify: bool = false      # save before every tick and report every confirmed tick's state (the test harness)
var onConfirmed: Callable     # (tick: int, state: SimState or null, out: String) -> void: the state after `tick` ticks once final
var keepFn: Callable          # (S, t) -> Variant: what to keep of tick t, read after its every run (a re-run's replaces the one before), handed
                              # over in order as t becomes final: takeKept. A read: it must write nothing in S (NetMoments.keep, the partner inset's)
var keepFirstOnly: bool = false   # tests only (moments_check's negative control): keep a tick's first run, as the game drew it, and not its re-runs'
var clock: Callable           # () -> int microseconds, for profiling only; unset in a game
var afterRestore: Callable    # tests only (the check's negative control): (S) -> void, called after every restore
var rollbackOn: bool = true   # tests only: false ignores late inputs that contradict a prediction (the negative control)
var perturb: Callable         # tests only (the desync check): (S, t) -> void, called after every run of tick t (a divergent peer)
var onRollback: Callable      # tests only: (restored boundary, frame) -> void, at every rollback (which ticks a re-run covers)
var beforeTick: Callable      # tests only: (S, t) -> void, before every run of tick t, after the save and any takeover (a test's
                              # own deterministic write, as a straight run makes it before the same tick)

# the AI's takeover (section 13)
var aiFrom: Dictionary = {}   # slot -> the tick from which the sim's own AI plays it (agreed: carried in every packet)
var dropped: Array = []       # slots this peer took from a peer that was gone (dropSlot), for a host's notice
var aiLate: int = 0           # tests only (the takeover check's negative control): this peer switches this many ticks late
var aiOnce: bool = false      # tests only: switch on a tick's first run only, not when a rollback runs it again
var _aiDone: Dictionary = {}  # with aiOnce: slots already switched once
var fillWrong: bool = false   # tests only: dropSlot fills with neutral inputs instead of the ones the ticks ran with
var fillDiff: int = 0         # dropSlot's filled ticks whose fill differs from what they ran with (0 unless fillWrong)
var takeoverLate: int = 0     # takeovers that arrived for a tick already run (each rolled back to it)
var takeoverRefused: int = 0  # takeovers of a slot this session doesn't have, refused (a bad packet that got past the host's checks, or with them off)

# desync detection (NetDesync): a digest of the confirmed state every checkEvery ticks, exchanged with the other peers
var checkEvery: int = 60      # ticks between checkpoints; 0 turns detection off
var hashChecks: bool = false  # also keep SimHash's gameplay hash at each checkpoint as it becomes final (hashFinal): a saved match's replay checkpoints (NetLan)
var hashFinal: Array = []     # [tick, gameplay hash] of the state after that many ticks, at each final checkpoint, in order (hashesDone() before reading)
## SimHash walks every column of the planet (about 25 ms at medium, more at a bigger size), so it is never run in the game's frame: once a
## checkpoint is final, its last run's copy (the snapshot the checkpoint already holds; SimHash reads a snapshot's own arrays) is hashed on
## a worker thread, and that copy goes back to the pool only after its job. The hashes are the same values as before, in the same order.
var hashJobs: Array = []      # [task id, snapshot] of each checkpoint hash still running
var hashesMain: int = 0       # SimHash runs on the game's thread (0 with the fix), and their time in microseconds
var hashUsMain: int = 0
static var hashOld: bool = false    # tests only: hash on every run of a checkpoint tick, in the frame, as before the fix (the byte-for-byte row)
static var hashLive: bool = false   # tests only (the control): hash the present state when a checkpoint becomes final, not its copy
var logRollbacks: bool = false   # keep [frame, depth] of every rollback (rollbackLog), at most ROLLBACK_LOG of them (NetLan's saved match)
var rollbackLog: Array = []
const ROLLBACK_LOG: int = 20000
var matchInfo: Dictionary = {}   # {seed, setup, ai}: the match, for a desync report's replay
var onDesync: Callable        # (session) -> void: called once, at the first mismatch; `desync` then holds it
var onCheck: Callable         # (boundary: int, digest: String) -> void: each checkpoint as it becomes final (tests, a log)
var chkCompare: bool = true   # tests only: false never compares (the desync check's negative control, a blind detector)
var chkStale: bool = false    # tests only: true keeps a checkpoint's first run, not its last (a detector that hashes guesses)
var chkPend: Dictionary = {}  # boundary -> [digest, NetSnapshot]: the state before the checkpoint tick, from its last run
var chkMine: Dictionary = {}  # boundary -> digest: confirmed here, not yet matched with every other peer's
var chkRemote: Dictionary = {}   # boundary -> digest: received, not yet matched
var chkSnaps: Dictionary = {} # boundary -> NetSnapshot: confirmed checkpoints since the last agreed one (included)
var chkOut: Array = []        # the newest confirmed [boundary, digest] pairs, for packets
var agreedTo: int = 0         # the newest checkpoint both sides agreed on (0: the start)
var checksMatched: int = 0
var chkReruns: int = 0        # checkpoint ticks run again by a rollback before they were final
var chkStaleWrong: int = 0    # tests only: with chkStale, re-runs whose state differed from the kept first run
var desync: Dictionary = {}   # the first mismatch: {tick, local, remote, lastAgreed, frame, replay, snap, agreedSnap}

var frame: int = 0            # ticks run so far: the next tick to run
var finalTo: int = 0          # the state after this many ticks is final and reported
var overAt: int = -1          # the match is over in the state after this many ticks, as the ticks last ran (a rollback moves it, or takes it away); -1: it isn't over
var inputs: Array = []        # per slot: tick -> packed intent, confirmed (local, or received)
var contig := PackedInt32Array()   # per slot: every tick below it has its confirmed input
var used: Array = []          # per slot: tick -> the packed intent the tick last ran with
var words: Array = []         # per slot: tick -> the second word, confirmed, only where it is not 0
var usedW: Array = []         # per slot: tick -> the second word the tick last ran with, only where it is not 0
var wordsLost: bool = false   # tests only: words received are dropped (word_check's negative control)
var wordRollback: bool = true # tests only: false ignores a late word that contradicts a prediction when the first word agrees
var outLog: Dictionary = {}   # tick -> digest of the feed and fx the tick last produced (NetSession.outDigest)
var kept: Dictionary = {}     # tick -> what keepFn kept of its last run, until the tick is final
var finalKept: Array = []     # what keepFn kept of the ticks that became final, oldest first, until takeKept; the newest KEEP_CAP
var snaps: Dictionary = {}    # boundary -> NetSnapshot of the state before that tick
var lastSaved: int = -1       # the newest boundary in snaps
var pool := NetSnapshot.Pool.new()
var _rollTo: int = -1         # the earliest tick a late input contradicted, -1 for none

# statistics
var stalls: int = 0           # frames the session waited (maxAhead reached)
var predictedTicks: int = 0   # tick runs that used at least one prediction
var mispredicted: int = 0     # remote inputs that differed from the prediction a tick ran with
var rollbacks: int = 0
var resimTicks: int = 0       # ticks run again
var maxDepth: int = 0         # the longest rollback, in ticks
var depthHist: Dictionary = {}   # rollback depth -> count
var resimThisFrame: int = 0
var resimFrames: PackedInt32Array = PackedInt32Array()   # per advance(): ticks re-simulated in that frame
var saves: int = 0
var restores: int = 0
var usStep: int = 0           # with a clock: time in SimCore.step (first runs and re-runs), in take() and in restore()
var usSave: int = 0
var usRestore: int = 0
var usSteps: int = 0          # steps timed


## S has had its newMatch (every peer the same seed, AI flags and setup). local is this peer's slot.
func _init(S_: SimState, local_: int, delay_: int = 2, players_: int = 2) -> void:
	S = S_
	local = local_
	delay = delay_
	players = players_
	contig.resize(players)
	for k in range(players):
		var d: Dictionary = {}
		for t in range(delay):
			d[t] = NEUTRAL
		inputs.append(d)
		used.append({})
		words.append({})
		usedW.append({})
		contig[k] = delay


## The confirmed frontier: every tick below it has every slot's input.
func confirmedFrontier() -> int:
	var c: int = contig[0]
	for k in range(1, players):
		c = mini(c, contig[k])
	return c


## False when the session is too far ahead of the confirmed inputs to run another tick (the host tries again next frame).
func canAdvance() -> bool:
	return frame - confirmedFrontier() < maxAhead


## The match is over for good: every tick up to its end ran on confirmed inputs, so no late input can take the end back, and the other PC's match ends on
## the same tick. Before that an end is a guess: a press still on its way can undo it (docs/net/own-ending.md).
func overFinal() -> bool:
	return overAt >= 0 and finalTo >= overAt


## One frame: the local intent for tick frame + delay, any rollback the received inputs call for, then one tick. Returns
## false (and takes nothing) when the session must wait.
func advance(localPacked: int, localWord: int = 0) -> bool:
	resimThisFrame = 0
	if not canAdvance():
		stalls += 1
		sync()
		resimFrames.append(resimThisFrame)
		return false
	addInput(local, frame + delay, localPacked, localWord)
	sync()
	_run(frame)
	frame += 1
	_confirm()
	resimFrames.append(resimThisFrame)
	return true


## An input for (slot, tick), local or received. Duplicates are ignored. One for a tick already run that differs from what
## it ran with marks a rollback, which sync() (or the next advance()) performs.
func addInput(k: int, t: int, p: int, w: int = 0) -> void:
	var d: Dictionary = inputs[k]
	if d.has(t) or (aiFrom.has(k) and t >= int(aiFrom[k])):   # a duplicate, or a tick the AI plays (a takeover supersedes it)
		return
	d[t] = p
	if wordsLost and k != local:
		w = 0
	if w != 0:
		words[k][t] = w
	_walk(k, contig[k])
	var wordOff: bool = wordRollback and int(usedW[k].get(t, 0)) != w
	if t < frame and (int(used[k].get(t, -1)) != p or wordOff):
		mispredicted += 1
		if rollbackOn and (_rollTo < 0 or t < _rollTo):
			_rollTo = t


## Perform a pending rollback and report what has become final.
func sync() -> void:
	if _rollTo >= 0:
		_rollback(_rollTo)
		_rollTo = -1
	_confirm()


## This peer's confirmed inputs from tick `since` on (at most `cap`), for a packet: [first tick, PackedInt64Array, second words]. The second
## words are one per input, or an empty array when all of them are 0, and then the packet has none.
func localSince(since: int, cap: int = 64) -> Array:
	var d: Dictionary = inputs[local]
	var out := PackedInt64Array()
	var t: int = since
	while d.has(t) and out.size() < cap:
		out.append(d[t])
		t += 1
	return [since, out, _wordsOf(local, since, t)]


## A slot's second words for ticks a to b, one each, or an empty array when all of them are 0.
func _wordsOf(k: int, a: int, b: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var w: Dictionary = words[k]
	if w.is_empty():
		return out
	var any: bool = false
	for t in range(a, b):
		var x: int = int(w.get(t, 0))
		any = any or x != 0
		out.append(x)
	return out if any else PackedInt32Array()


## The packed intent a slot's tick runs with now: the confirmed one, or the prediction (neutral where the AI plays it).
func inputFor(k: int, t: int) -> int:
	var d: Dictionary = inputs[k]
	if d.has(t):
		return d[t]
	if aiFrom.has(k) and t >= int(aiFrom[k]):
		return NEUTRAL
	var last: int = contig[k] - 1
	return (int(d[last]) if last >= 0 else NEUTRAL) & ~EDGE_MASK


## The second word a slot's tick runs with now: the confirmed one, or the prediction (0 where the AI plays it).
func wordFor(k: int, t: int) -> int:
	if inputs[k].has(t):
		return int(words[k].get(t, 0))
	if aiFrom.has(k) and t >= int(aiFrom[k]):
		return 0
	return predictWord(int(words[k].get(contig[k] - 1, 0)))


## What a prediction makes of a slot's last confirmed second word.
static func predictWord(w: int) -> int:
	var keep: int = w & (WORD_DODGE_HELD | WORD_TARGET_MANUAL)
	return (w & WORD_HELD) | keep if (w & 1) != 0 else keep


## The intent a packed pair stands for: what every run of a tick, a spectator and a straight run step the sim with.
static func intentOf(p: int, w: int = 0) -> SimIntent:
	var i: SimIntent = SimIntent.unpack(p)
	if w != 0 and SimInputData.right_stick_on():   # the second word only with the right stick on, as SimReplay.play reads it
		SimIntent.unpack2(w, i)
	return i


## True when (slot, tick)'s input is confirmed: received or local, or a tick the AI plays.
func hasInput(k: int, t: int) -> bool:
	return inputs[k].has(t) or (aiFrom.has(k) and t >= int(aiFrom[k]))


## A confirmed input (hasInput true): the packed intent, neutral on a tick the AI plays.
func confirmedInput(k: int, t: int) -> int:
	return int(inputs[k][t]) if inputs[k].has(t) else NEUTRAL


## What a packet acknowledges of slot k: every tick below it is held (contig, or the takeover's tick once every input
## below it is in: the slot's peer has nothing more to send).
func ackOf(k: int) -> int:
	return contig[k] if contig[k] < NEVER else int(aiFrom.get(k, contig[k]))


## contig[k] from `from` (every tick below it has its input): past the last contiguous input, or NEVER once that reaches
## the slot's takeover.
func _walk(k: int, from: int) -> void:
	if from >= NEVER:
		return
	var d: Dictionary = inputs[k]
	var c: int = from
	var end: int = int(aiFrom[k]) if aiFrom.has(k) else NEVER
	while c < end and d.has(c):
		c += 1
	contig[k] = NEVER if c >= end else c


## Slot k is the sim's own AI from tick t on (a takeover, local or received). The earliest tick wins, so peers that heard
## two converge; inputs for the slot at t or later are dropped (superseded). One for a tick already run marks a rollback
## to it, as a late input does: with t at least the proposer's frame + delay, the proposer's own input for t travels with
## the record or after it, so no peer can have confirmed tick t without knowing it.
func takeover(k: int, t: int) -> void:
	if k < 0 or k >= players:   # not a slot of this match: refused here too, so nothing indexes past the players whatever reaches it
		takeoverRefused += 1
		return
	if aiFrom.has(k) and int(aiFrom[k]) <= t:
		return
	aiFrom[k] = t
	var d: Dictionary = inputs[k]
	for u in d.keys():
		if u >= t:
			d.erase(u)
	var dw: Dictionary = words[k]
	for u in dw.keys():
		if u >= t:
			dw.erase(u)
	_walk(k, mini(contig[k], t))
	if t < finalTo:
		push_error("NetSession: a takeover of slot %d at tick %d, which is already final (%d)" % [k, t, finalTo])
	if t < frame:
		takeoverLate += 1
		if _rollTo < 0 or t < _rollTo:
			_rollTo = t


## The takeovers as a packet's `ai` field: [[slot, tick], ...]. Sent in every packet once there is one (a few bytes).
func takeoverList() -> Array:
	var out: Array = []
	for k in aiFrom:
		out.append([int(k), int(aiFrom[k])])
	return out


## This peer proposes that slot k becomes the sim's AI: at frame + delay, the first tick whose input it has not sent (a
## player who leaves, or hands the pad to the computer; a host told the slot's player left). Returns the tick.
func proposeTakeover(k: int) -> int:
	var t: int = frame + delay
	takeover(k, t)
	return int(aiFrom[k])


## The slot's peer is gone (a host's timeout): the slot becomes the AI's at frame + delay, and its missing inputs below that
## are the ones those ticks ran with (the predictions; neutral-edged guesses for the ticks not run yet), so this peer rolls
## nothing back. Returns the tick. Only this peer carries on with the slot's peer; a later return would need a state.
func dropSlot(k: int) -> int:
	var t: int = frame + delay
	if aiFrom.has(k) and int(aiFrom[k]) <= t:
		return int(aiFrom[k])
	var d: Dictionary = inputs[k]
	for u in range(mini(contig[k], t), t):
		if not d.has(u):
			var ran: int = int(used[k].get(u, inputFor(k, u)))
			var ranW: int = int(usedW[k].get(u, 0)) if used[k].has(u) else wordFor(k, u)
			d[u] = NEUTRAL if fillWrong else ran
			if ranW != 0 and not fillWrong:
				words[k][u] = ranW
			fillDiff += 1 if int(d[u]) != ran and u < frame else 0
	dropped.append(k)
	takeover(k, t)
	return t


func _run(t: int) -> void:
	var ins: Array = []
	if not slotOf.is_empty():
		ins.resize(S.stage.fights.size() * 2)
	var predicted: bool = false
	for k in range(players):
		var p: int = inputFor(k, t)
		if not hasInput(k, t):
			predicted = true
		used[k][t] = p
		var w: int = wordFor(k, t)
		if w != 0:
			usedW[k][t] = w
		else:
			usedW[k].erase(t)
		if slotOf.is_empty():
			ins.append(intentOf(p, w))
		else:
			ins[slotNow(S, slotOf[k]) if followBodies else int(slotOf[k])] = intentOf(p, w)
	if checkEvery > 0 and t > 0 and t % checkEvery == 0 and t > finalTo:
		if chkPend.has(t):
			chkReruns += 1
			if chkStale and NetDesync.digest(S) != chkPend[t][0]:
				chkStaleWrong += 1
		if not (chkStale and chkPend.has(t)):
			_checkpoint(t)
	if verify or (predicted and (lastSaved < 0 or t - lastSaved >= saveEvery)):
		if not snaps.has(t):
			_save(t)
	if predicted:
		predictedTicks += 1
	_switch(t)
	if beforeTick.is_valid():
		beforeTick.call(S, t)
	if presentOut and t == frame and S.stage != null:   # fight 0's events from the last tick shown: a host holding another fight never drains them, and the step clears the others' at their own next tick only
		var o = S.out if S.stage.cur == 0 else S.stage.fights[0].out
		o.feed.clear()
		o.fx.clear()
	var t0: int = clock.call() if clock.is_valid() else 0
	SimCore.step(S, ins)
	if clock.is_valid():
		usStep += clock.call() - t0
		usSteps += 1
	if perturb.is_valid():
		perturb.call(S, t)
	if not SimCore.ended(S):
		overAt = -1
	elif overAt < 0 or overAt > t + 1:
		overAt = t + 1   # (a re-run from after the end keeps it)
	if onConfirmed.is_valid():
		outLog[t] = outDigest(S)
	if keepFn.is_valid() and not (keepFirstOnly and kept.has(t)):
		kept[t] = keepFn.call(S, t)   # before the tick's events are dropped below; a re-run's record replaces the run before's
	if presentOut and t == frame and not lateCues.is_empty():
		_giveLate(t)
	if not (presentOut and t == frame):   # a game's new tick keeps every fight's feed and fx for the game to draw (the other fight's too: docs/architecture/cross-fights.md); a re-run's are dropped, as the first run's were drawn
		if presentOut and not lateCues.is_empty():
			_holdLate(t)
		S.out.feed.clear()
		S.out.fx.clear()
		if S.stage != null:
			for i in range(1, S.stage.fights.size()):
				S.stage.fights[i].out.feed.clear()
				S.stage.fights[i].out.fx.clear()


## Where the body that started in slot s is now, as a slot: fight i's pair are slots 2i and 2i + 1. A trade (SimStage.trade) moves bodies between fights; a body is known by its keys ("p1" for slot 0).
static func slotNow(S: SimState, s: int) -> int:
	var key: String = "p%d" % (s + 1)
	var st = S.stage
	for i in range(st.fights.size()):
		var pair: Array = S.fighters if i == st.cur else st.fights[i].fighters
		for j in range(pair.size()):
			if pair[j].keys == key:
				return i * 2 + j
	return s


## Before tick t, on every run of it: a slot whose takeover is at t becomes the sim's AI (after the save and the checkpoint,
## so the state before tick t is the same in every run and in a straight run that toggles before tick t).
func _switch(t: int) -> void:
	for k in aiFrom:
		if int(k) < 0 or int(k) >= players:
			continue   # not a slot of this match (takeover() refuses one; this is the second guard, so nothing here indexes past the players)
		if t != int(aiFrom[k]) + aiLate or (aiOnce and _aiDone.has(k)):
			continue
		var slot: int = slotNow(S, int(slotOf[k])) if not slotOf.is_empty() and S.stage != null else int(k)   # with two fights a player's slot is the sim's, where his body is now
		var f = SimStage.bodies(S)[slot] if S.stage != null else S.fighters[slot]
		if f.ai == null:
			SimCore.toggleAI(S, slot)
			_aiDone[k] = true


func _save(t: int) -> void:
	var t0: int = clock.call() if clock.is_valid() else 0
	snaps[t] = NetSnapshot.take(S, pool)
	if clock.is_valid():
		usSave += clock.call() - t0
	saves += 1
	lastSaved = maxi(lastSaved, t)


func _rollback(r: int) -> void:
	var s: int = -1
	for b in snaps:
		if b <= r and b > s:
			s = b
	if s < 0:
		push_error("NetSession: no snapshot at or before tick %d (frame %d): the inputs can no longer be honoured" % [r, frame])
		return
	for b in snaps.keys():   # the saves after s belong to the timeline being replaced: the restore writes into them
		if b > s:
			pool.put(snaps[b])
			snaps.erase(b)
	lastSaved = s
	var t0: int = clock.call() if clock.is_valid() else 0
	NetSnapshot.restore(S, snaps[s], pool)
	if clock.is_valid():
		usRestore += clock.call() - t0
	if afterRestore.is_valid():
		afterRestore.call(S)
	restores += 1
	if onRollback.is_valid():
		onRollback.call(s, frame)
	var depth: int = frame - s
	rollbacks += 1
	if logRollbacks and rollbackLog.size() < ROLLBACK_LOG:
		rollbackLog.append([frame, depth])
	resimTicks += depth
	resimThisFrame += depth
	maxDepth = maxi(maxDepth, depth)
	depthHist[depth] = int(depthHist.get(depth, 0)) + 1
	for t in range(s, frame):
		_run(t)


## Report the ticks that have become final, then drop what no rollback can need: saves older than the newest one at or
## before the confirmed frontier, and the per-tick records below it.
func _confirm() -> void:
	var c: int = mini(confirmedFrontier(), frame)
	while finalTo < c:
		var b: int = finalTo + 1
		if onConfirmed.is_valid():
			var st: SimState = S if b == frame else (snaps[b].root if snaps.has(b) else null)
			onConfirmed.call(b, st, outLog.get(b - 1, ""))
		outLog.erase(b - 1)
		if kept.has(b - 1):
			finalKept.append(kept[b - 1])
			kept.erase(b - 1)
			if finalKept.size() > KEEP_CAP:
				finalKept.pop_front()
		for k in range(players):
			used[k].erase(b - 1)
			usedW[k].erase(b - 1)
		finalTo = b
		if checkEvery > 0 and b % checkEvery == 0:
			_confirmCheck(b)
	var keep: int = -1
	for b in snaps:
		if b <= c and b > keep:
			keep = b
	for b in snaps.keys():
		if b < keep:
			pool.put(snaps[b])
			snaps.erase(b)


## The state before tick t (after t ticks) as a checkpoint candidate: its digest and a snapshot, replaced by a re-run.
func _checkpoint(t: int) -> void:
	if chkPend.has(t):
		pool.put(chkPend[t][1])
	chkPend[t] = [NetDesync.digest(S), NetSnapshot.take(S, pool)]
	if hashChecks and hashOld:
		var u0: int = Time.get_ticks_usec()
		chkPend[t].append(SimHash.stateHash(S).gameplay)   # the old path: on every run of tick t, in the frame; the last one's becomes final
		hashUsMain += Time.get_ticks_usec() - u0
		hashesMain += 1


## Checkpoint b has become final: its last run's digest is this peer's, to send and to compare.
func _confirmCheck(b: int) -> void:
	if b == frame and not chkPend.has(b):
		_checkpoint(b)   # the present: tick b has not run yet
	if not chkPend.has(b):
		push_error("NetSession: checkpoint %d has no state" % b)
		return
	var e: Array = chkPend[b]
	chkPend.erase(b)
	for t in chkPend.keys():   # older candidates can no longer be needed
		if t < b:
			pool.put(chkPend[t][1])
			chkPend.erase(t)
	chkMine[b] = e[0]
	if hashChecks:
		_reapHashes()
		if e.size() > 2:
			hashFinal.append([b, e[2]])
		elif hashLive:
			hashFinal.append([b, SimHash.stateHash(S).gameplay])   # the control: the present state, ticks after b
			hashesMain += 1
		else:
			_hashLater(b, e[1])
	if onCheck.is_valid():
		onCheck.call(b, e[0])
	if desync.is_empty():
		chkSnaps[b] = e[1]
	else:
		_put(e[1])   # after a desync only its two snapshots are kept
	chkOut.append([b, e[0]])
	if chkOut.size() > 4:
		chkOut.pop_front()
	_compareChecks()


## A digest another peer confirmed for boundary t.
func addRemoteCheck(t: int, d: String) -> void:
	if t <= agreedTo or chkRemote.has(t):
		return
	chkRemote[t] = d
	_compareChecks()


func _compareChecks() -> void:
	if not chkCompare or not desync.is_empty():
		return
	var ts: Array = chkMine.keys()
	ts.sort()
	for t in ts:
		if not chkRemote.has(t):
			continue
		if chkRemote[t] != chkMine[t]:
			hashesDone()   # the report reads the checkpoint copies: no job is still walking one
			desync = {"tick": t, "local": chkMine[t], "remote": chkRemote[t], "lastAgreed": agreedTo, "frame": frame,
				"replay": NetDesync.replayOf(self, matchInfo, t), "snap": chkSnaps[t], "agreedSnap": chkSnaps.get(agreedTo)}
			if onDesync.is_valid():
				onDesync.call(self)
			return
		checksMatched += 1
		agreedTo = t
		for o in chkMine.keys():   # an older one whose digest never arrived is passed: this one vouches for the state
			if o <= t:
				chkMine.erase(o)
		chkRemote.erase(t)
		for b in chkSnaps.keys():   # keep only the newest agreed snapshot and the ones after it
			if b < t:
				_put(chkSnaps[b])
				chkSnaps.erase(b)


## Checkpoint b's gameplay hash, of its final run's copy, on a worker thread. Its slot in hashFinal holds the tick now and the hash once the
## job is done.
func _hashLater(b: int, snap: NetSnapshot) -> void:
	var slot: Array = [b, ""]
	hashFinal.append(slot)
	var root: SimState = snap.root
	var id: int = WorkerThreadPool.add_task(func() -> void: slot[1] = SimHash.stateHash(root).gameplay)
	hashJobs.append([id, snap])


## The jobs that have finished are let go of (a task is waited on once, which frees it).
func _reapHashes() -> void:
	var left: Array = []
	for j in hashJobs:
		if WorkerThreadPool.is_task_completed(int(j[0])):
			WorkerThreadPool.wait_for_task_completion(int(j[0]))
		else:
			left.append(j)
	hashJobs = left


## Wait for every checkpoint hash still running: before hashFinal is read (a saved file), a desync report, and close.
func hashesDone() -> void:
	for j in hashJobs:
		WorkerThreadPool.wait_for_task_completion(int(j[0]))
	hashJobs.clear()


## A checkpoint copy back to the pool, after its hash job if it has one (the pool hands its objects to the next save).
func _put(snap: NetSnapshot) -> void:
	for i in range(hashJobs.size()):
		if hashJobs[i][1] == snap:
			WorkerThreadPool.wait_for_task_completion(int(hashJobs[i][0]))
			hashJobs.remove_at(i)
			break
	pool.put(snap)


## Every slot's confirmed inputs from tick `since` up to the confirmed frontier (at most `cap` ticks), for a spectator:
## [first tick, [PackedInt64Array per slot], [second words per slot: one each, or empty when all are 0]].
func confirmedSince(since: int, cap: int = 64) -> Array:
	var upto: int = mini(confirmedFrontier(), since + cap)
	var per: Array = []
	var perW: Array = []
	for k in range(players):
		var a := PackedInt64Array()
		for t in range(since, upto):
			a.append(confirmedInput(k, t))
		per.append(a)
		perW.append(_wordsOf(k, since, upto))
	return [since, per, perW]


## The session's confirmed inputs as a SimReplay-style input list: [tick, slot, packed, second word], only where a slot's input
## changed, for ticks below `upto`.
func confirmedLog(upto: int) -> Array:
	var out: Array = []
	for k in range(players):
		var last: int = -1
		var lastW: int = 0
		for t in range(upto):
			var p: int = confirmedInput(k, t)
			var w: int = int(words[k].get(t, 0))
			if p != last or w != lastW:
				out.append([t, k, p, w])
				last = p
				lastW = w
	return out


## What keepFn kept of the ticks that became final since the last call, oldest first: each tick once, from the run that stands, so
## nothing in it was only predicted (docs/net/confirmed-moments.md).
func takeKept() -> Array:
	var a: Array = finalKept
	finalKept = []
	return a


## Free the saves and the pool (their objects can point at each other).
func close() -> void:
	hashesDone()
	for b in snaps:
		pool.put(snaps[b])
	snaps.clear()
	for t in chkPend:
		pool.put(chkPend[t][1])
	chkPend.clear()
	for b in chkSnaps:
		pool.put(chkSnaps[b])
	chkSnaps.clear()
	desync.clear()
	pool.clear()


## What a tick told its host: the feed lines (the director's decisions as text) and the fx events, as one digest.
static func outDigest(S_: SimState) -> String:
	if S_.out.feed.is_empty() and S_.out.fx.is_empty():
		return ""
	var h := SimHash.Hasher.new()
	for l in S_.out.feed:
		h.num(l.t)
		h.text(l.tag)
		h.text(l.sub)
	SimHash.hashFx(h, S_.out.fx)
	return h.hex()


## A re-run tick's events are dropped, so a warning its first run didn't have (the other player's press came late) would
## never be heard or seen. Those are held for the next new tick. Presentation only: nothing of the sim's state is touched.
func _holdLate(t: int) -> void:
	if _lateAt < 0 or t <= _lateAt:   # the first re-run since a new tick, or back over ticks already re-run: a new pass
		_latePass += 1
		_passFrom = t
	_lateAt = t
	for fi in range(_fightCount()):
		for e in _outOf(fi).fx:
			if e.type == "cue" and lateCues.has(e.kind) and not _given(fi, e, t):
				_givenCues.append([t, fi, e.kind, e.actor, e.text, e.source, _latePass])
				_heldCues.append([fi, e])


## A new tick's own cues are noted as given; the held ones go out ahead of them, so a "start" never follows its "end".
func _giveLate(t: int) -> void:
	for fi in range(_fightCount()):
		var o = _outOf(fi)
		for e in o.fx:
			if e.type == "cue" and lateCues.has(e.kind):
				_givenCues.append([t, fi, e.kind, e.actor, e.text, e.source, _latePass])
		var at: int = 0
		for h in _heldCues:
			if h[0] == fi:
				o.fx.insert(at, h[1])
				at += 1
	_heldCues.clear()
	_latePass += 1
	_lateAt = -1
	if _givenCues.size() > 64:
		_givenCues = _givenCues.filter(func(r): return r[0] > t - 4 * LATE_NEAR)


func _fightCount() -> int:
	return S.stage.fights.size() if S.stage != null else 1


## Fight i's output list: the current fight's is S.out.
func _outOf(i: int):
	return S.out if S.stage == null or i == S.stage.cur else S.stage.fights[i].out


## Whether a cue a re-run found is one already given: alike, and near. Each given one answers once in a pass, its own
## tick's event first, so two that are alike and close (an aim moved and back, a strike wound up twice) are both kept.
func _given(fi: int, e, t: int) -> bool:
	var hit = null
	for r in _givenCues:
		if r[6] != _latePass and r[1] == fi and r[2] == e.kind and r[3] == e.actor and r[4] == e.text and r[5] == e.source and int(r[0]) >= _passFrom and absi(int(r[0]) - t) <= LATE_NEAR:
			if int(r[0]) == t:
				hit = r
				break
			if hit == null:
				hit = r
	if hit == null:
		return false
	hit[0] = t   # where the match now has it
	hit[6] = _latePass
	return true
