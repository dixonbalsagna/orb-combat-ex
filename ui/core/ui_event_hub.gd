class_name UiEventHub
extends RefCounted
## The HUD's brain: folds the sim's events (spec-wounds.md section 4) and state patches into fighter models, wound
## cards, barks, the banner and the director feed, and enforces the readability caps. It is a pure view model:
##   - it reads events and never writes the sim; it draws no random numbers (animation is time-driven);
##   - it is fed by the mock (ui/mock/ui_mock_feed.gd) today and by the sim's fx stream once the wear slice lands.
## Events arrive as Dictionaries or as objects with the same field names (the sim's FxEvent); see norm().
##
## Assumed event shapes (S1 in docs/architecture/wounds-plan.md fixes the first four; the rest are proposals, listed
## as a wish-list in docs/ui/hud-spec.md section 10 so the sim can match or the HUD can adapt):
##   region_stage {actor, region, stage[, internal]}   region_broken {actor, region}   brink_enter/brink_exit {actor}
##   rally {actor, region}   heat_stage {actor, stage}   boil_over {actor}   facade_crack {actor}   shame_stack {actor, n}
##   drop_act {actor}   revision_reprint {actor, revision[, region]}   hatch_open {actor, station, dur}   chip_stage {actor, stage}
##   fold_flicker / fold_start / unfold {}   finisher_start {actor, target}   ko {winner, loser}
##   window_open {actor, kind: parry|chain, dur[, n]}   cinematic_start {actor, kind, dur} / cinematic_end {}
##   lock_lost {actor[, dur]}   bark {speaker, text[, cues, priority, dur, setpiece]}   banner {text, col, dur}   shake {k}
##   state {actor, ...}  (a patch of the fields in UiFighterModel: stance, tier, momentum, charge, ego, hidden, ...)

enum Mode { NORMAL, HAZARD, CINEMATIC }

const REGION_IDS: Array = ["head", "core", "arms", "legs", "mantle"]
const STATION_IDS: Array = ["head", "chest", "back", "hip"]
const FEED_KEEP := 40
const PRIO_BREAK := 1
const PRIO_STAGE := 2
const PRIO_TOAST := 3


class Card:
	var slot: int = 0            # 0 or 1 (a fighter's column); -1 = a world card (top centre)
	var key: String = ""         # merge key: same key on the same slot updates one card instead of stacking a second
	var title: String = ""
	var sub: String = ""
	var region: String = ""      # the region highlighted in the card's body glyph ("" for none)
	var regions: Array = []      # a compressed card (facade cracks): the regions it lists
	var stage: int = -1          # 0..3 for the pattern chip, -1 for none
	var kind: String = "wound"   # wound, internal, state, world
	var priority: int = 2
	var age: float = 0.0
	var life: float = 1.5
	var wait: float = 0.0
	var shown: bool = false
	var fading: bool = false     # evicted early: the remaining life is the fade


class Bark:
	var slot: int = 0
	var text: String = ""
	var cues: Array = []         # [{at, gesture, intensity}]
	var priority: int = 2        # line-system.md: finisher 5, transformation 4, set piece 3, reaction 2, ambient 1
	var age: float = 0.0
	var dur: float = 2.0         # the hold after the text has finished revealing
	var setpiece: bool = false
	var reveal_time: float = 0.0
	var fired: int = 0           # how many cues have fired
	var wait: float = 0.0
	var style: String = "caption"   # caption, thought (an inner line: smaller, leaning, softer) or shout
	var kind: String = "line"       # Narrative's kind: line, reply, retort, callback, jewel or thought (dialogue-director.md section 5)
	var fighter: bool = true        # a fighter speaks it (false for a crowd or narrator line, which gets no face)
	var chained: bool = false       # it took the place of a line of the same speaker that had just ended: its panel carries on (no fade out and in, which a flash check reads as the panel going and coming)
	var face: bool = false          # this line has a face cut-in (decided when it becomes visible)
	var face_expr: String = "neutral"


var models: Array = []           # UiFighterModel
var _bark_end: Dictionary = {}   # slot -> the clock when its last bark ended (for chaining)
var cards: Array = []            # visible Card
var waiting: Array = []          # queued Card
var world_card: Card = null
var barks: Array = []            # visible Bark
var bark_wait: Array = []        # queued Bark
var feed: Array = []             # {t, tag, sub}
var banner: Dictionary = {}      # {text, col, dur, age} or empty; the wave banner also has cover (true) and hs (0 fresh, 1 held back, 2 back for good)
var banner_covered := false      # set by the HUD each frame (a view fact, never the sim's): a player's body stands where the banner's words would be (or did a moment ago)
var banner_cut: Dictionary = {}   # {text} of a wave banner a body has cut short: its slot stays held (no hint takes it) until the body has been clear for BANNER_CLEAR_HOLD
const BANNER_READ_MIN := 1.0   # a wave banner is held back only until it has been shown for this long; once it has, a body in its place ends it
const BEHIND_SECONDS := 1.5          # how long the behind-you hint stays, still, against every other line
const BEHIND_COUNTS_AFTER := 1.0     # it counts toward the first three only once it has been up this long
const BEHIND_TAUGHT := 3          # a run's first warned swings from behind that say what to do (first-five-minutes item 7)
var swing_behind: Dictionary = {}   # a body swinging from behind: its slot to the clock time its arrow is shown at once until (UiMany.eased)
var _behind_n: Array = [0, 0]   # how many each seat has been taught this run
var _behind_pending: Array = [false, false]   # a behind-you hint is up and not yet counted
var _behind_up: Array = [0.0, 0.0]   # how long the pending hint has been up
var horde: Dictionary = {}       # a horde run (Simulation's horde cues): {wave, present {slot: bool}, pack {slot: 1 in the fight | 2 flying}, down {slot: bool}, end "" | cleared | down | time}; empty in every other match
var struggle: Dictionary = {}    # the finisher struggle on the brink fighter: {actor, beats, half, resolve, t, res, end_t, last}
var telegraph: Dictionary = {}   # the finisher's kind while it winds up: {actor, target, kind, age, end}; the read that answers it is a stance
var alert: Dictionary = {}       # the beam answer alert (Encounter's beam_charge and beam_window cues, docs/ui/beam-answer-alert.md): {phase "charge" or "window", shooter, target, level, dur (seconds, hand to arrival), dodge_from (ticks before arrival the dodge opens), age}
var alert_other: Dictionary = {}   # the same for the other player while `alert` is theirs-not-this-one: in split screen each half shows its own (Accessibility: one mark per half); the newest is `alert`
var tug: Dictionary = {}         # the beam struggle (Encounter's beam_struggle, beam_pulse, beam_surge, beam_stray and beam_end cues, and Clash.mid): {a, d, end_n, k, pulse_t, age, mid (0 at a's hands to 1 at d's, -1 unknown), marks: [{slot, kind, age}], end, end_t}
const TUG_MARK_LIFE := 0.45      # seconds a surge or a stray mark stays at the meeting point
## The cue caption (the accessibility option edge_captions): {text, left} where `left` is seconds, or -1 until the cue ends. The HUD draws it only when the option is on.
var caption: Dictionary = {}
## The Captions setting's lines for sounds (UiSoundCaptions); the HUD switches them on with the setting.
var sounds := UiSoundCaptions.new()


func _cap(text: String, secs: float) -> void:
	caption = {"text": text, "left": secs} if text != "" else {}


const TUG_END_HOLD := 1.0        # seconds the end of a struggle stays drawn
const IN_BEAM_HOLD := 0.5        # seconds IN THE BEAM stays after the last tick inside: continuous through a beam, and never more than two changes a second
const STRUGGLE_CUES: Array = ["beam_struggle", "beam_pulse", "beam_surge", "beam_stray", "beam_close", "beam_end"]   # the cues that belong to a beam struggle; every other beam_ cue is not one
var hint: Dictionary = {}        # the tutorial's hint line: {id, key, text, kind (hint, nudge, done), age}
var beats: Dictionary = {}       # tutorial beat id to state (start, done, skipped)
var keep_hints: bool = false     # accessibility: a hint stays up after its beat is done, until the next one
var no_contest: bool = false     # Encounter's match ending (docs/director/pending/match-ending): the planet gave way with nobody having touched anything: no KO, straight to the rematch card
var winner: int = -1             # the slot that won the KO (-1 until there is one), for the match-over card
var frame_n: int = 0                # advance() calls so far: two refusal cues for one press arrive in the same frame, and say their word once
var refuse_seen: Dictionary = {}   # "slot:word" to the frame it was last said in
var brink_calls: int = 0           # brink_call cues seen this match (the mark itself is read from the sim's state: UiSimBridge.calls)
var refuse_n: Dictionary = {}    # refusal_words: how many times each reason has been said to each slot this match ("slot:code" to count)
var struggle_n: int = 0          # struggle_teach: the beam struggles of this match so far (the first three teach the push)
var winners: Array = []          # cross_end (2v2): the winning team's starting slots, from the last KO's `winners` (empty in a 1v1 or when the host sends none)
var match_over: bool = false     # a KO has happened: the match-end feedback button shows
var _opened_slot: int = -1      # who the last brink_open opened: the own_ending cue that may follow it names the other fighter
var own_ko: bool = false        # this end was a person's own ending: the match-over card waits for the body to land (UiHud)
var own_flying: bool = false     # ... and the body is still in the air
var _ko_worded: bool = false     # the K.O. banner of the present end has been taken up (set_result raises it when the end came with no event)
var act: int = 1                 # the director's invisible act (nothing shows it; the feed names it)
var mood_band: String = ""       # the fight's mood band: calm, tense or frenzied (the feed names it)
var damage: Dictionary = {"structures": 0, "craters": 0}   # the world's damage, for the chip and the match-over card (docs/ui/damage-chip.md); the sim's people counters are not read here (RL-257)
var mode: int = Mode.NORMAL
var cinematic_left: float = 0.0
var cinematic_kind: String = ""
var hazard_left: float = 0.0
var t_now: float = 0.0             # the match clock the HUD keeps: it stands still while the sim is paused (sim_paused)
var sim_paused: bool = false       # a pausing set piece froze the sim (pause_start .. pause_end): fight-time timers and prompts hold, presentation runs on
var sim_pause_kind: String = ""    # transform, world or timecap
var intro_active: bool = false     # the intro phase (intro_start .. clock_start): the HUD is hidden and the fight-time timers hold, as for a sim pause
var intro_kind: String = ""        # how it ended: "full" or "skip" ("" while it runs or before any)
var intro_t: float = 0.0           # real seconds since intro_start (the skip hint appears after intro_delay)
var intro_delay: float = 0.0       # seconds before a press can skip (intro_start's delay)
var intro_left: float = 0.0        # real seconds it may still last (intro_start's dur): the safety if its clock_start is lost
var intro_since: float = 99.0      # real seconds since clock_start (the HUD fades in over the first half second)
var sim_pause_left: float = 0.0    # real seconds the pause may still last (pause_start's dur): the safety if its pause_end is lost
var face_times: Array = []         # fight-time starts of the cut-ins the rate cap counts (UiFaces, faces.json rate)
var move_names: Dictionary = {}    # upper-case move names (a fighter's signature): a banner that is only a move name is dropped (Orb: the fighter shouts it, there is no name card)
var damage_age: float = 99.0       # seconds since the world damage last changed (the chip dims at rest)
var stats: Dictionary = {}       # counters for the readability tests and the demo's status line
var captions_on: bool = true
var reduced_motion: bool = false
var cap_limit: int = 99          # the host lowers this where the screen is small (portrait: one card per side)


func _init() -> void:
	reset()


func reset() -> void:
	cards.clear()
	waiting.clear()
	world_card = null
	barks.clear()
	bark_wait.clear()
	feed.clear()
	banner = {}
	banner_covered = false
	banner_cut = {}
	horde = {}
	struggle = {}
	telegraph = {}
	hint = {}
	tug = {}
	alert = {}
	alert_other = {}
	sounds.reset()
	beats = {}
	match_over = false
	own_ko = false
	own_flying = false
	_ko_worded = false
	no_contest = false
	winner = -1
	winners = []
	refuse_n = {}
	refuse_seen = {}
	frame_n = 0
	brink_calls = 0
	struggle_n = 0
	act = 1
	mood_band = ""
	damage = {"structures": 0, "craters": 0}
	damage_age = 99.0
	mode = Mode.NORMAL
	cinematic_left = 0.0
	cinematic_kind = ""
	hazard_left = 0.0
	t_now = 0.0
	sim_paused = false
	sim_pause_kind = ""
	sim_pause_left = 0.0
	intro_active = false
	intro_kind = ""
	intro_t = 0.0
	intro_delay = 0.0
	intro_left = 0.0
	intro_since = 99.0
	face_times = []
	stats = {"cards_shown": 0, "cards_merged": 0, "cards_dropped": 0, "cards_evicted": 0, "cards_withheld": 0,
		"barks_shown": 0, "barks_cut": 0, "barks_suppressed": 0, "toasts_skipped": 0, "max_cards_visible": 0,
		"max_barks_visible": 0, "events": 0, "faces_shown": 0, "faces_capped": 0, "banners_move_name": 0}
	for m in models:
		m.reset_wounds()


## Set up the fighters: ids are readout profile ids; names are what the plates show.
func setup_fighters(ids: Array, names: Array) -> void:
	models.clear()
	for i in range(ids.size()):
		var m := UiFighterModel.new()
		m.setup(i, str(ids[i]), str(names[i]) if i < names.size() else "")
		models.append(m)
	reset()


## The names of the fighters' moves that must never be carded as a banner (Orb: no move-name card). The bridge passes each fighter's signature name.
func set_move_names(names: Array) -> void:
	for n in names:
		var k: String = str(n).strip_edges().to_upper()
		if k != "":
			move_names[k] = true


func model(slot: int) -> UiFighterModel:
	if slot < 0 or slot >= models.size():
		return null
	return models[slot]


# --- Event intake -------------------------------------------------------------------------------------------------

const _FIELDS: Array = ["type", "actor", "target", "region", "stage", "internal", "n", "text", "dur", "k", "col", "kind",
	"station", "revision", "speaker", "cues", "priority", "setpiece", "winner", "loser", "chance", "survived", "attacker", "victim", "tier", "version", "cover", "beats", "half_width", "resolve", "lead", "result", "action", "available", "dur_ticks", "clean_ticks", "weight", "state", "stance", "act", "band", "id", "text_key", "display", "cell", "source", "mode", "launcher_ready", "launcher_rest_left", "over", "winners"]   # over and winners: the `ko` event's (2v2: a first KO is not the match's end). norm() only copies what is listed, so without them a real FxEvent read as over=true and the first KO opened the match-over card


## Any event (a Dictionary, or an object with these properties such as the sim's FxEvent) as a Dictionary.
static func norm(e) -> Dictionary:
	if e is Dictionary:
		return e
	var d := {}
	if e is Object:
		for f in _FIELDS:
			var v = e.get(f)
			if v != null:
				d[f] = v
	return d


static func _region(v) -> String:
	if v is String:
		return v
	if v is int or v is float:
		var i := int(v)
		if i >= 0 and i < REGION_IDS.size():
			return REGION_IDS[i]
	return ""


static func _stage(v) -> int:
	if v is String:
		var i: int = UiLook.STAGE_NAMES.find(v)
		return maxi(0, i)
	if v is int or v is float:
		return clampi(int(v), 0, 3)
	return 0


static func _station(v) -> int:
	if v is String:
		return maxi(0, STATION_IDS.find(v))
	if v is int or v is float:
		return clampi(int(v), 0, 3)
	return 0


func consume_all(events: Array) -> void:
	_carry_ahead(events)
	for e in events:
		consume(e)
	_carried = false


## A felled Pile-On body that flies on leaves its place for a flight slot (cue horde_carry: actor the flight slot, text the place; docs/sim/fall-flight-api.md). The sim has already renamed the batch's events to the
## new slot, so what the HUD holds for the body moves over BEFORE any of them is read.
var _carried: bool = false   # this batch's carries are already moved

func _carry_ahead(events: Array) -> void:
	if horde.is_empty():
		return
	for e in events:
		if (e is Dictionary or e is Object) and str(e.get("type")) == "cue" and str(e.get("kind")) == "horde_carry":
			_carry(str(e.get("text")).to_int(), int(e.get("actor")))
			_carried = true


## Place k and flight slot j change bodies, as SimHorde._swap does: the models (everything the HUD remembers of a body), its cards, its spoken lines and its timers. Nothing else of the HUD's names a pack body.
func _carry(k: int, j: int) -> void:
	if k < 2 or k >= SimHorde.placeEnd() or not SimHorde.isFlight(j) or j >= models.size():
		return
	var gone: UiFighterModel = models[k]
	var spare: UiFighterModel = models[j]
	models[k] = spare
	models[j] = gone
	spare.slot = k
	gone.slot = j
	for c in cards + waiting:
		c.slot = _swapped_slot(c.slot, k, j)
	for b in barks + bark_wait:
		b.slot = _swapped_slot(b.slot, k, j)
	for d in [_bark_end, _lost_trail_left]:
		var had_k = d.get(k)
		var had_j = d.get(j)
		d.erase(k)
		d.erase(j)
		if had_k != null:
			d[j] = had_k
		if had_j != null:
			d[k] = had_j


static func _swapped_slot(v: int, a: int, b: int) -> int:
	return b if v == a else (a if v == b else v)


## The sim's effect events the HUD does not draw (the last branch of consume's match, which does nothing for them): most of what a tick emits. They are counted and dropped before norm() turns the event
## into a dictionary field by field (an event is an object, and norm reads fifty fields of it).
const _NOT_DRAWN: Dictionary = {"revision_fill_reset": true, "encore_start": true, "encore_end": true, "guard_fall": true, "spark": true, "ring": true, "debris": true, "dust": true, "splash": true,
	"fire": true, "after": true, "charge": true, "crater": true, "scorch": true, "beamSplash": true, "tick": true}


func consume(e) -> void:
	if UiFast.on and (e is Dictionary or e is Object):
		var ty = e.get("type")
		if ty is String and _NOT_DRAWN.has(ty):
			stats["events"] += 1
			return
	var d: Dictionary = norm(e)
	var type: String = str(d.get("type", ""))
	if type == "":
		return
	if d.get("text") is String:
		var shown: String = UiData.display_text(str(d["text"]))   # a roster name in an event's text (K.O.  PROTAGONIST WINS) is drawn as its display name
		if shown != str(d["text"]):
			d = d.duplicate()
			d["text"] = shown
	stats["events"] += 1
	var actor: int = int(d.get("actor", -1)) if d.has("actor") else -1
	var m: UiFighterModel = model(actor)
	match type:
		"match_start":
			reset()
		"state":
			patch(actor, d)
		"region_stage":
			_on_region_stage(m, d)
		"region_broken":
			if m != null:
				_set_region(m, _region(d.get("region")), 3, bool(d.get("internal", false)))
		"brink_enter":
			if m != null and not m.brink:
				m.brink = true
				m.brink_age = 0.0
				_pop(m, UiLook.CROWN_HOLD_MAJOR)
				_card(m.slot, "brink", UiData.t("card.brink"), "", "", -1, "state", PRIO_BREAK)
				var br: Dictionary = UiSoundCaptions.rule_by_id("brink")
				if not br.is_empty():
					sounds.offer("brink.%d" % m.slot, UiSoundCaptions.words(br, m.name, 0), br)   # the same line as Audio's call for it, when that is on
		"intro_start":
			intro_active = true
			intro_kind = ""
			intro_t = 0.0
			intro_delay = float(d.get("delay", 0.0))
			intro_left = float(d.get("dur", 6.0)) + 1.5
			intro_since = 99.0
		"clock_start":
			if intro_active:
				intro_active = false
				intro_kind = str(d.get("kind", "full"))
				intro_since = 0.0
		"last_stand_ready":
			if m != null:
				var dur: float = float(d.get("dur", 20.0))
				m.last_stand_left = dur
				m.last_stand_dur = maxf(dur, 1.0)
				_card(m.slot, "last_stand", UiData.t("card.last_stand"), UiData.fmt("card.last_stand_sub", {"n": int(round(dur))}), "", -1, "state", PRIO_BREAK)
		"last_stand_end":
			if m != null:
				m.last_stand_left = 0.0
		"brink_open":
			# The rival has won the set-up against the fighter on the brink (actor): the finisher is next. The brink read repeats the card, with a line that says what it means (UiData brink_read).
			if m != null and m.brink and UiData.feature("brink_read"):
				_opened_slot = m.slot
				_card(m.slot, "brink", UiData.t("card.brink"), UiData.t("card.brink_open_sub"), "", -1, "state", PRIO_BREAK)
		"brink_exit":
			if m != null:
				m.brink = false
				_pop(m, UiLook.CROWN_HOLD_MAJOR)
		"damage":
			# A hit does NOT pop the crown (Art's flashes own emotion; the crown owns wear, and wear is a stage change).
			# It only marks the region, for the silhouette's flash. The event's `number` is ignored: no numbers.
			var vf = d.get("victim", -1)
			if (vf is int or vf is float) and float(vf) >= 0.0:
				var vm: UiFighterModel = model(int(vf))
				if vm != null:
					vm.mark_hit(_region(d.get("region")))
					vm.last_hit_kind = str(d.get("kind", ""))   # light, medium (the core's third weight), heavy, blast, beam, guard ...
					vm.last_hit_mode = str(d.get("mode", ""))   # brawl_light, brawl_medium or brawl_heavy on a kind-blast hit
		"rally":
			_on_rally(m, d)
		"heat_stage":
			_on_heat(m, int(d.get("stage", 0)))
		"boil_over":
			if m != null:
				_pop(m, UiLook.CROWN_HOLD_MAJOR)
			if m != null:
				m.heat_stage = 0
				m.boil_flash = 0.8
				_card(m.slot, "boil", UiData.t("card.boil_over"), "", "core", 3, "internal", PRIO_BREAK)
		"facade_crack":
			_on_facade(m)
		"shame_stack":
			if m != null:
				var was: int = m.shame
				m.shame = clampi(int(d.get("n", was + 1)), 0, 3)
				if m.shame > was:
					_card(m.slot, "shame", UiData.t("card.shame"), "", "", -1, "state", PRIO_TOAST)
		"drop_act":
			if m != null:
				m.unrestrained = true
				_card(m.slot, "drop_act", UiData.t("card.drop_act"), "", "", -1, "state", PRIO_BREAK)
		"revision_reprint":
			if m != null:
				m.revision = int(d.get("revision", m.revision + 1))
				var rr: String = _region(d.get("region"))
				if rr != "" and m.has_region(rr):
					m.patch_region = rr
					m.region_age[rr] = 0.0
					m.region_dir[rr] = -1
					m.stage[rr] = maxi(0, int(m.stage[rr]) - 1)
					m.true_stage[rr] = m.stage[rr]
		"hatch_open":
			if m != null:
				m.hatch_open = true
				m.hatch_t = 0.0
				m.chip_station = _station(d.get("station", m.chip_station))
				var st: String = UiData.t("station." + STATION_IDS[m.chip_station])
				_card(m.slot, "hatch", UiData.fmt("card.hatch_open", {"station": st}), "", "", -1, "state", PRIO_STAGE)
		"hatch_close":
			if m != null:
				m.hatch_open = false
		"chip_stage":
			if m != null:
				var cs: int = clampi(int(d.get("stage", 0)), 0, 3)
				var worse: bool = cs > m.chip_stage
				m.chip_stage = cs
				if worse and cs > 0:
					_card(m.slot, "chip", UiData.fmt("card.chip_stage", {"stage": UiData.t("chip_stage." + str(cs))}), "", "", cs, "state", PRIO_BREAK if cs >= 2 else PRIO_STAGE)
		"fold_flicker":
			_world("fold", UiData.t("card.fold_flicker"))
		"fold_start":
			_world("fold", UiData.t("card.fold_start"))
			_cinematic(-1, "fold", _dur(d, 4.0))
		"unfold":
			_world("fold", UiData.t("card.unfold"))
		"finisher_start":
			_cinematic(actor, "finisher", _dur(d, 3.0))
			var fk: String = str(d.get("kind", ""))
			if UiData.reads().get("finisher_counter", {}).has(fk):
				telegraph = {"actor": actor, "target": int(d.get("target", -1)) if d.has("target") else -1, "kind": fk, "age": 0.0, "end": -1.0}
		"ko":
			telegraph = {}
			# cross_end (2v2, Simulation's cross-end): the `ko` event carries `over`, false for a first KO (his team still has someone standing). Absent, it is true: a 1v1 and every older host read as before.
			var ko_over: bool = bool(d.get("over", true)) or not UiData.feature("cross_end")
			var lo: UiFighterModel = model(int(d.get("loser", -1)))
			if lo != null:
				lo.ko = true
			if ko_over:
				match_over = true   # the match-over card waits for the last KO (SimCore.ended), never a first one
				winner = int(d.get("winner", -1))
				winners = []
				if UiData.feature("cross_end") and d.get("winners") is Array:
					for w in d["winners"]:
						winners.append(int(w))
			elif lo != null:
				lo.out = true
				if not lo.ai:
					_teach(lo, UiData.t("prompt.cross_out"), [], 3600.0, 0.0, true)   # "You're out. Your partner fights on": in the legend for as long as the match goes on
					_world("out", UiData.t("prompt.cross_out"))
			_cinematic(int(d.get("winner", -1)), "ko", _dur(d, 3.0))
		"pause_start":
			# Q10: the sim is frozen for dur seconds. The HUD's fight-time windows, prompts and timers hold until pause_end.
			sim_paused = true
			sim_pause_kind = str(d.get("kind", ""))
			sim_pause_left = float(d.get("dur", 0.0)) + 0.5
		"pause_end":
			sim_paused = false
			sim_pause_kind = ""
			sim_pause_left = 0.0
		"cinematic_start":
			_cinematic(actor, _kind(d, "transformation"), _dur(d, 2.5))
		"cinematic_end":
			cinematic_left = 0.0
			cinematic_kind = ""
			for mm in models:
				mm.cinematic = ""
		"window_open":
			_on_window(m, d)
		"chain":
			if m != null:
				m.chain_n = int(d.get("n", m.chain_n))
				m.chain_t = 0.0
				m.chain_dur = float(d.get("dur", 0.6))
		"lock_lost":
			if m != null and UiData.feature("hiding"):
				m.lost_trail = true
				_lost_trail_left[m.slot] = float(d.get("dur", 2.0))
		"struggle_open":
			_on_struggle_open(d)
		"finisher_contest":
			if not struggle.is_empty():
				struggle["end_t"] = float(struggle["t"])
			if not telegraph.is_empty():
				telegraph["end"] = float(telegraph["age"])
		"struggle_pulse":
			_on_pulse(d)
		"press_ack":
			_on_press_ack(m, d)
		"cue":
			# The brawl's acknowledgements arrive as a cue named press_ack: its text is the kind and its source the face button (x, y, a or b), when it says.
			var ck: String = str(d.get("kind", ""))
			if ck == "press_ack":
				_on_press_ack(m, {"kind": str(d.get("text", "")), "cell": str(d.get("source", ""))})
			elif ck == "own_ending" and str(d.get("text", "")) == "open":
				# Right after brink_open, and only when a person did the opening: their own full-charge blow can end it too, and the opened fighter's card says so (Encounter, docs/director/pending/own-ending).
				var om: UiFighterModel = model(_opened_slot)
				if om != null and om.brink and UiData.feature("brink_read"):
					_card(om.slot, "brink", UiData.t("card.brink"), UiData.t("card.brink_sub"), "", -1, "state", PRIO_BREAK)
			elif ck == "windup":
				_on_windup(m, d)
			elif ck.begins_with("horde_"):
				_on_horde(ck, d, actor)
			elif ck == "launcher_open" and m != null:
				m.launcher_open = true
			elif ck == "launcher_close" and m != null:
				m.launcher_open = false
			elif ck == "blow":
				_on_blow(m, d)
			elif ck == "stick_release":
				_stage_clear(m)
				if UiData.feature("beam_teach") and m != null and not m.ai and str(d.get("text", "")) == "beam" and str(d.get("source", "")) == "0":
					var flicks: int = int(UiPrefs.get_value("taught_flick_n", 0))
					if flicks < 3:
						_teach(m, UiData.t("prompt.teach_flick"), ["strike"], 1.5)   # a flick with RB fires the quick beam (level 0): only a hold is a charged one (the first three times)
						UiPrefs.set_value("taught_flick_n", flicks + 1)
			elif ck == "slam_hint":
				_slam_hint(m)   # Encounter's cue: a quick down flick on a foe in the air (docs/ui/slam-hint.md)
			elif ck == "chase_ready":
				if UiData.feature("beam_teach") and m != null and not m.ai:
					var chases: int = int(UiPrefs.get_value("taught_chase_n", 0))
					if chases < 3:
						if _teach(m, UiData.t("prompt.teach_chase"), ["light", "heavy", "signature"], 3.0):   # a send a press can chase (Encounter's chase-tap): the first three times, with the attack buttons beside it; it waits (and is not counted) while the behind-you hint holds the row
							UiPrefs.set_value("taught_chase_n", chases + 1)
			elif ck == "press_refused":
				_refusal(m, str(d.get("source", "")))   # Encounter's director-side drops (docs/controls/refusals.md): source stun_limit, queue_expired or block_lockout
			elif ck == "stick_refused":
				_stage_clear(m)
				_refusal(m, str(d.get("source", "")))   # the sim's cue: text the stick's direction, source the reason
			elif ck == "stick_stage":
				_on_stage(m, d)   # Encounter's charge stage: k the stage, n the count, source capped when it stopped at what the energy pays
			elif ck == "beam_warn":
				_on_beam_warn(m, d)   # a beam from the other fight of a 2v2 is on this fighter's line (text the shooter's slot, source the side when the sim says it)
			elif ck == "outside":
				_on_outside(m, d)   # this fighter's press became a blow from outside: text start, whiff or hit
			elif ck == "outside_hit":
				_on_outside_hit(m, d)   # a blow from outside landed on this fighter (source finisher when it broke his finisher)
			elif ck == "brink_call":
				brink_calls += 1   # his partner's cue to come (the ring map's mark follows the brink in state)
			elif ck == "no_contest":
				if UiData.feature("versus_flow"):
					no_contest = true
					match_over = true   # there is no KO, so the match-over card is the next screen: it opens at once (UiHud), with no winner
			elif ck == "beam_charge" or ck == "beam_window":
				_on_alert_cue(ck, d)
			elif ck == "push_mode" and UiData.beam_trial():
				_on_push_mode(m, str(d.get("text", "")))   # the trial, at a struggle's start: the stick or the face buttons
			elif (ck == "beam_inside" or ck == "beam_touch") and UiData.beam_trial():
				if m != null and not m.ai:
					m.in_beam_left = IN_BEAM_HOLD   # the trial: this fighter (a person's) is taking beam damage now
			elif STRUGGLE_CUES.has(ck):
				_on_tug_cue(ck, d)   # only the struggle's own cues: a plain beam's (beam_fire, beam_stage, beam_aim and the rest) must not open a struggle record
			elif ck == "miss":
				_on_miss(m, d)
			elif ck == "energy_land" and m != null:
				m.land_kind = str(d.get("source", "")).to_lower()
				m.land_t = 0.0
			elif ck == "burst" and m != null:
				if str(d.get("text", "")) == "start":
					m.flurry_dots = 0
			else:
				var uk: String = "cue_unread_" + ck   # a cue kind the HUD has no reading for (blow, miss, charge_full, energy_reach, energy_land, double_hit, burst ...): counted, for the report
				stats[uk] = int(stats.get(uk, 0)) + 1
		"weight_set":
			if m != null:
				_set_weight(m, _weight_name(d.get("weight", "light")))
		"sig_queued":
			if m != null:
				_sig_state(m, str(d.get("state", "queued")))
		"stance_set":
			if m != null:
				_set_stance(m, d.get("stance", m.stance))
		"tutorial_beat":
			_on_beat(d)
		"tutorial_hint":
			_on_hint(d)
		"act_change":
			act = int(d.get("act", act))
			feed_line(t_now, "ACT", str(act))
		"mood_band":
			mood_band = str(d.get("band", ""))
			feed_line(t_now, "MOOD", mood_band.to_upper())
		"transform_ready":
			if m != null:
				m.avail["transform"] = true   # the rising edge; the bridge keeps it true while f.act.formReady is
		"transform":
			if m != null:
				m.avail["transform"] = false   # the form was taken
				m.hold["transform"] = 0.0
		"availability":
			if m != null:
				var act: String = str(d.get("action", ""))
				if m.avail.has(act):
					m.avail[act] = bool(d.get("available", true)) if d.get("available") != null else true
		"bark":
			_on_bark(d)
		"chain_ender":
			# The heavier last impact of a chain: a CHAIN xN banner (Narrative's label); the impact itself is Rendering's.
			var cn: int = int(d.get("n", 0))
			if cn >= 2 and not UiData.feature("minimal_hud"):   # a chain counter is withdrawn (docs/design/minimal-hud.md)
				banner = {"text": UiData.fmt("state.chain", {"n": cn}), "col": UiLook.WARN, "dur": 1.2, "age": 0.0}
		"banner":
			if UiData.feature("quiet_hints") and _quiet_banner(str(d.get("text", ""))):
				return   # a refusal or a power-up in letters across the sky: the plate says it (the signature chip, the tier pips) and the pad knocks
			if move_names.has(UiData.display_text(str(d.get("text", ""))).strip_edges().to_upper()):   # the sim's banner is the move's key from the rename on: compare the words a player reads
				stats["banners_move_name"] += 1   # a move's name is shouted by the fighter, not carded
				return
			banner = {"text": UiData.banner(str(d.get("text", ""))).to_upper(), "col": str(d.get("col", UiLook.INK)), "dur": float(d.get("dur", 1.4)), "age": 0.0}
			if str(d.get("text", "")).begins_with("K.O."):
				banner["ko"] = true
				_ko_worded = true
		"shake":
			if float(d.get("k", 0.0)) >= UiLook.HAZARD_SHAKE_K:
				hazard_left = UiLook.HAZARD_HOLD
		"world":
			var before: Array = [damage["structures"], damage["craters"]]
			damage["structures"] = int(d.get("structures", damage["structures"]))
			damage["craters"] = int(d.get("craters", damage["craters"]))
			if before != [damage["structures"], damage["craters"]] and t_now > 0.0:
				damage_age = 0.0
		# Events the HUD deliberately does not draw (docs/ui/hud-spec.md section 9): the Empress's paperwork is diegetic
		# only (Orb), the Encore's mend gauge reads through her posture, damage numbers would be a health bar in disguise.
		"revision_fill_reset", "encore_start", "encore_end", "guard_fall", "spark", "ring", \
		"debris", "dust", "splash", "fire", "after", "charge", "crater", "scorch", "beamSplash", "tick":
			pass
		_:
			pass


## quiet_hints: the sim's banners that are the plate's job. A refused signature or blast (NEED 45 KI, SIGNATURE RECHARGING) is answered by the pad's knock and the signature chip; a power-up (LOUPE POWERS UP  TIER 2) by the
## tier pips filling. The result words (PARRY, DODGED, a KO) stay.
func _quiet_banner(text: String) -> bool:
	var t: String = text.strip_edges().to_upper()
	return t.begins_with("NEED ") or t == "SIGNATURE RECHARGING" or t.contains(" POWERS UP ")


var _lost_trail_left: Dictionary = {}


## The "world" event's effect without the event: what the bridge hands over every frame (the sim's counters), applied as consume() would. The count of events is kept as consume() keeps it.
func set_damage(structures: int, craters: int) -> void:
	stats["events"] += 1
	var changed: bool = structures != damage["structures"] or craters != damage["craters"]
	damage["structures"] = structures
	damage["craters"] = craters
	if changed and t_now > 0.0:
		damage_age = 0.0


const _PATCH_KEYS: Array = ["horde_stage", "stance", "tier", "charge", "momentum", "ego", "hidden", "charging", "flung", "floored", "skid", "practice", "frozen", "sig_cost", "name", "title", "ai", "chip_station", "device", "form_free", "form_cue_left", "last_stand_left", "energy", "recipe", "stance_armed", "launcher_ready", "launcher_rest_left", "launcher_rest_total", "rs_held"]


func patch(actor: int, d: Dictionary) -> void:
	var m: UiFighterModel = model(actor)
	if m == null:
		return
	var old_stance: int = m.stance
	for k in _PATCH_KEYS:
		if d.has(k):
			# Hiding is removed from the base game (a future fighter); with the flag off the hidden state is ignored.
			m.set(k, (bool(d[k]) and UiData.feature("hiding")) if k == "hidden" else (UiData.display_name(str(d[k])) if k == "name" else d[k]))
	if d.has("launcher_ready") or d.has("launcher_rest_left"):
		m.launcher_known = true   # the director sends it (ready: bool, restLeft: seconds): from now the plate says LAUNCH or RESTING
	if d.has("aura") and d["aura"] is Color:
		m.aura_raw = d["aura"]
		m.aura = UiLook.lane(m.id, m.aura_raw)
	elif d.has("aura") and d["aura"] is String:
		m.aura_raw = Color.html(d["aura"])   # the fighter's own colour, not run through a preset's remap
		m.aura = UiLook.lane(m.id, m.aura_raw)
	if d.has("stance"):
		m.stance = clampi(int(d["stance"]), 0, 3)
		if m.stance != old_stance:
			m.stance_prompt_t = 0.0   # the stance prompt shows for a moment whenever the stance changes
	if d.has("stance_mask"):
		var old_kind: int = m.stance_kind
		m.stance_mask = int(d["stance_mask"])
		m.stance_kind = UiStance.kind_of_mask(m.stance_mask)
		if m.stance_kind != old_kind:
			m.stance_flash_t = 0.0   # the badge pulses when the stance changes, so a rival's change is seen
			m.stance_kind_t = 0.0    # and the legend and the prompt row show for 3 s
			m.stance_prompt_t = 0.0
	if d.has("beats") and d["beats"] is Array:
		m.beats = d["beats"]
	for act in ["transform", "special"]:
		if d.has("hold_" + act):
			m.hold[act] = clampf(float(d["hold_" + act]), 0.0, 1.0)
		if d.has("avail_" + act):
			m.avail[act] = bool(d["avail_" + act])
	if d.has("tier"):
		m.tier = clampi(int(d["tier"]), 1, 4)
	if d.has("weight"):
		_set_weight(m, _weight_name(d["weight"]))
	if d.has("sig_queued"):
		m.sig_queued = bool(d["sig_queued"])
		if not m.sig_queued:
			m.sig_funded = false
			m.sig_cap_t = 0.0
	if d.has("sig_funded"):
		m.sig_funded = bool(d["sig_funded"]) and m.sig_queued
	if m.stance != old_stance:
		m.stance_flash_t = 0.0
	if d.has("wear") and d["wear"] is Dictionary:
		for r in d["wear"]:
			if m.has_region(r):
				m.wear[r] = float(d["wear"][r])


func feed_line(t: float, tag: String, sub: String) -> void:
	feed.append({"t": t, "tag": UiData.display_text(tag), "sub": UiData.display_text(sub)})
	while feed.size() > FEED_KEEP:
		feed.pop_front()


# --- Wounds -------------------------------------------------------------------------------------------------------

func _on_region_stage(m: UiFighterModel, d: Dictionary) -> void:
	if m == null:
		return
	var r: String = _region(d.get("region"))
	if r == "" or not m.has_region(r):
		return
	_set_region(m, r, _stage(d.get("stage")), bool(d.get("internal", false)))


func _set_region(m: UiFighterModel, r: String, st: int, internal: bool) -> void:
	if r == "" or not m.has_region(r):
		return
	if internal:
		var was_i: int = m.internal_stage
		m.internal_stage = st
		if st > was_i and st > 0:
			_pop(m, UiLook.CROWN_HOLD_STAGE)
			var word: String = UiData.t("internal_stage." + UiLook.STAGE_NAMES[st])
			_card(m.slot, "internal", UiData.fmt("card.internal", {"region": UiData.t("region.core"), "stage": word}), "", "core", st, "internal", PRIO_BREAK if st == 3 else PRIO_STAGE)
		return
	var prev_true: int = int(m.true_stage[r])
	m.true_stage[r] = st
	var drawn: int = _masked(m, st)
	var prev_drawn: int = int(m.stage[r])
	if drawn != prev_drawn:
		m.stage[r] = drawn
		m.region_age[r] = 0.0
		m.region_dir[r] = 1 if drawn > prev_drawn else -1
	if st <= prev_true:
		return   # a recovery: the crown and silhouette update quietly, cards announce only what got worse
	if drawn < st:
		stats["cards_withheld"] += 1   # the Proud front holds: a battered or bruised card is withheld (spec section 3)
		return
	_pop(m, UiLook.CROWN_HOLD_MAJOR if st == 3 else UiLook.CROWN_HOLD_STAGE)
	_stage_card(m, r, st)


func _masked(m: UiFighterModel, st: int) -> int:
	if m.pride_holds and st < 3:
		return 0
	return st


func _stage_card(m: UiFighterModel, r: String, st: int) -> void:
	if st <= 0:
		return
	var title: String = UiData.fmt("card.region_stage", {"region": UiData.t("region." + r), "stage": UiData.t("stage." + UiLook.STAGE_NAMES[st])})
	var prio: int = PRIO_BREAK if st == 3 else (PRIO_STAGE if st == 2 else PRIO_TOAST)
	_card(m.slot, r, title, "", r, st, "wound", prio)


func _on_rally(m: UiFighterModel, d: Dictionary) -> void:
	if m == null:
		return
	var r: String = _region(d.get("region"))
	if r != "" and m.has_region(r):
		m.stage[r] = 2
		m.true_stage[r] = 2
		m.region_age[r] = 0.0
		m.region_dir[r] = -1
	m.brink = false
	_pop(m, UiLook.CROWN_HOLD_MAJOR)
	var key: String = "card.rally." + m.id
	var title: String = UiData.t(key)
	if title == key:
		title = UiData.t("card.rally")
	_card(m.slot, "rally", title, "", r, 2, "state", PRIO_BREAK)


func _on_heat(m: UiFighterModel, st: int) -> void:
	if m == null:
		return
	var up: bool = st > m.heat_stage
	m.heat_stage = clampi(st, 0, 3)
	if up and st > 0:
		_card(m.slot, "heat", UiData.t("card.heat." + str(st)), "", "core", -1, "internal", PRIO_STAGE)


func _on_facade(m: UiFighterModel) -> void:
	if m == null or not m.pride_holds:
		return
	m.pride_holds = false
	m.facade_age = 0.0
	_pop(m, UiLook.CROWN_HOLD_MAJOR)
	var listed: Array = []
	for r in m.regions:
		var tr: int = int(m.true_stage[r])
		if tr != int(m.stage[r]):
			m.stage[r] = tr
			m.region_age[r] = 0.0
			m.region_dir[r] = 1
			if tr > 0:
				listed.append(r)
	var c := _card(m.slot, "facade", UiData.t("card.facade_crack"), "", "", -1, "wound", PRIO_BREAK)
	if c != null:
		c.regions = listed
		c.sub = " · ".join(listed.map(func(x): return UiData.t("region." + x)))


# --- Windows, cinematics, barks -----------------------------------------------------------------------------------

const TICK := 1.0 / 60.0
const STRUGGLE_BEATS: Array = [-18, 0, 18, 36, 54]   # docs/controls/rulings.md section 8: count-in at -18 and 0, scored 18, 36, 54


## The finisher struggle opens for the fighter on the brink (Controls, rulings section 8). Beats are ticks relative to
## contestOpen; those at or below 0 are the count-in (shown, not scored). half_width is +-4 ticks, +-8 with the assist.
## The event arrives `lead` ticks (18) before contestOpen, so the count-in rings can close.
func _on_struggle_open(d: Dictionary) -> void:
	var beats: Array = d.get("beats") if d.get("beats") is Array and not (d.get("beats") as Array).is_empty() else STRUGGLE_BEATS.duplicate()
	var half: int = int(d.get("half_width", 0))
	var lead: int = int(d.get("lead", 0))
	var res: Dictionary = {}
	for b in beats:
		res[int(b)] = "" if int(b) > 0 else "count"
	struggle = {"actor": int(d.get("actor", -1)), "beats": beats, "half": half if half > 0 else 4, "resolve": int(d.get("resolve", 0)) if int(d.get("resolve", 0)) > 0 else 66,
		"t": -float(lead if lead > 0 else 18) * TICK, "res": res, "end_t": -1.0}


## A press was acknowledged (Controls, stage-c-spec.md section 5): `kind` is weight_light, weight_heavy, weight_fallback, sig_queued,
## sig_cancelled, sig_funded, sig_expired or sig_fired. There is no timing press any more, so this only drives the weight mark and
## the signature chip (the ack shows within a frame: the same call updates the model the plate reads).
func _on_press_ack(m: UiFighterModel, d: Dictionary) -> void:
	if m == null:
		return
	match str(d.get("kind", "")):
		"weight_light":
			_set_weight(m, "light")
		"weight_medium":
			_set_weight(m, "medium")
		"weight_heavy":
			_set_weight(m, "heavy")
		"weight_fallback":
			m.weight_fallback_t = 0.0
		"sig_queued":
			_sig_state(m, "queued")
		"sig_cancelled":
			_sig_state(m, "cancelled")
		"sig_funded":
			_sig_state(m, "funded")
		"sig_expired":
			_sig_state(m, "expired")
		"sig_fired":
			_sig_state(m, "fired")
			m.rs_spent = true   # the beam left, struggle or not
		"chase_no_ki", "chase_late":
			_refusal(m, str(d.get("kind", "")))   # Encounter's press-wait: a chase press with no energy, or one that ran out
		"refused", "energy", "held", "lapsed", "empty", "stunned":   # stunned: a press made in a stun, cleared by Encounter's press-wait; it shows as a refused press does
			# A press that did not become a blow: a short grey mark on the button's glyph (docs/ui/hud-spec.md section 47). The signature that cannot start is B, a
			# light spent by the energy family is X; the others name their button (`cell`), or default to X.
			var kind: String = str(d.get("kind", ""))
			var cell: String = str(d.get("cell", "")).to_lower()
			if not ["x", "y", "a", "b"].has(cell):
				cell = "b" if kind == "refused" else "x"
			m.press_ack_kind = kind
			m.press_ack_cell = cell
			m.press_ack_t = 0.0
			if kind == "stunned":
				_refusal(m, kind)   # a press made in a stun: the cross on its button, and the word


static func _weight_name(v) -> String:
	if v is String:
		var w: String = str(v).to_lower()
		return w if ["light", "medium", "heavy"].has(w) else "light"
	return "heavy" if int(v) >= 2 else ("medium" if int(v) == 1 and UiStance.three() else ("heavy" if int(v) >= 1 else "light"))


## The director's wind-up of a medium (Y) or a heavy (B): `text` start (`source` the face button; its length is the data's, stances.json `_windup_ticks`; `n` the landing tick)
## or end (`k` the result: 1 thrown, 2 stopped by a blow, 3 lost, 4 a miss). The ring fills over the wind-up; a stopped, lost or missed one leaves the grey mark.
func _on_windup(m: UiFighterModel, d: Dictionary) -> void:
	if m == null:
		return
	var cell: String = str(d.get("source", "")).to_lower()
	match str(d.get("text", "")):
		"start":
			if not ["x", "y", "a", "b"].has(cell):
				return
			m.charge_cell = cell
			m.charge_t = 0.0
			var dur_ticks: float = float(d.get("dur", 0.0))   # the wind-up alone in live ticks (docs/director/brawl-c2.md section 7); the data's length when the cue has none
			m.charge_dur = (dur_ticks / 60.0) if dur_ticks > 0.0 else UiStance.windup_ticks(cell) / 60.0
			m.charge_on = true
		"end":
			if UiData.feature("full_sign"):
				_stage_clear(m)   # a charge that was lost or thrown says so here; no stage cue follows it
			var res: int = int(d.get("k", 0))
			var c2: String = cell if ["x", "y", "a", "b"].has(cell) else m.charge_cell
			m.charge_on = false
			if res >= 2 and ["x", "y", "a", "b"].has(c2):
				m.press_ack_kind = {2: "refused", 3: "lapsed", 4: "empty"}.get(res, "lapsed")
				m.press_ack_cell = c2
				m.press_ack_t = 0.0


## The brawl's blow cue (docs/director/brawl-c2.md section 7): `text` light, medium, heavy, bolt, blast or release, `k` 1 for a flurry blow. The plate's weight chip names it for a moment;
## a flurry blow lights the next dot of X's ring. When the cue carries `run` (the target's run of unanswered blows) and `run_to`, the target's plate shows the run (the pips and the caret).
func _on_blow(m: UiFighterModel, d: Dictionary) -> void:
	if m == null:
		return
	var kind: String = str(d.get("text", "")).to_lower()
	if ["light", "medium", "heavy", "bolt", "blast", "release"].has(kind):
		m.blow_kind = kind
		m.blow_t = 0.0
	if int(d.get("k", 0)) == 1:
		m.flurry_dots = (m.flurry_dots % 10) + 1
		m.flurry_t = 0.0
	if d.has("run") and int(d.get("run_to", 0)) > 0:   # Simulation's FxEvent carries run and run_to as 0 on every cue by default: only a run with a length is a run
		var tm: UiFighterModel = model(int(d.get("target", -1)))
		if tm != null:
			tm.run_n = clampi(int(d["run"]), 0, 8)
			tm.run_to = clampi(int(d.get("run_to", 4)), 1, 8)
			tm.run_t = 0.0


## refusal_words: a press or release that could not do what it asked says why in a short word at the edge (the legend's teaching row), the first REFUSE_FIRST_N times per reason per match; after that the pad's knock
## (Controls) is all. `code` is the sim's reason: `stick_refused`'s source, or a `press_ack` kind. A reason with no word in `prompt.refuse_<code>` is silent and counted (stats refusal_unread_<code>).
const REFUSE_FIRST_N := 3
const REFUSE_SECONDS := 1.5


## The input hub's refusals (docs/controls/refusals.md: SimInputHub.take_refusals() gives [{slot, code, tick, button}]): the host passes each one here. Controls' codes are the word keys.
func refusal(slot: int, code: String) -> void:
	_refusal(model(slot), code)


func _refusal(m: UiFighterModel, code: String) -> void:
	if m == null or m.ai or code == "" or not UiData.feature("refusal_words"):
		return
	var key: String = "prompt.refuse_" + code
	if not UiData.has_term(key):
		var uk: String = "refusal_unread_" + code
		stats[uk] = int(stats.get(uk, 0)) + 1
		return
	var word: String = UiData.t(key)
	var seen_k: String = "%d:%s" % [m.slot, word]
	if int(refuse_seen.get(seen_k, -1)) == frame_n:
		return   # the same word for the same person in the same frame is one refusal told twice (the director's cue and the input hub's list, or two codes for one word): said once, counted once
	refuse_seen[seen_k] = frame_n
	var k: String = "%d:%s" % [m.slot, code]
	var n: int = int(refuse_n.get(k, 0))
	if n >= REFUSE_FIRST_N:
		return
	refuse_n[k] = n + 1
	_teach(m, word, [], REFUSE_SECONDS)


## slam_hint (docs/ui/slam-hint.md): Game Design's slam (slam-and-pace.md section 1) is a full stick hold. Encounter sends `slam_hint` (text the direction) when a person's quick down flick lands on a foe in the air and so does
## not send. UI says "Hold to slam" for it, the first SLAM_FIRST_N times ever (a profile count, like the flick and chase lines). A computer is never told.
const SLAM_FIRST_N := 3
func _slam_hint(m: UiFighterModel) -> void:
	if m == null or m.ai or not UiData.feature("slam_hint") or not UiData.feature("beam_teach"):
		return
	var n: int = int(UiPrefs.get_value("taught_slam_n", 0))
	if n >= SLAM_FIRST_N:
		return
	UiPrefs.set_value("taught_slam_n", n + 1)
	_teach(m, UiData.t("prompt.teach_slam"), ["strike"], 1.5)


## co-op 2v2 (docs/ui/pending/coop-marks/README.md). Words for a blow from outside the fight: the first REFUSE_FIRST_N times per kind per match, then nothing (as the refusal words); the computer is never told.
func _outside_word(m: UiFighterModel, code: String, secs: float) -> void:
	if m == null or m.ai or not UiData.feature("outside_words"):
		return
	var key: String = "prompt.outside_" + code
	if not UiData.has_term(key):
		return
	var k: String = "o%d:%s" % [m.slot, code]
	var n: int = int(refuse_n.get(k, 0))
	if n >= REFUSE_FIRST_N:
		return
	refuse_n[k] = n + 1
	_teach(m, UiData.t(key), [], secs)


func _on_outside(m: UiFighterModel, d: Dictionary) -> void:
	match str(d.get("text", "")):
		"start":
			_outside_word(m, "start", REFUSE_SECONDS)
		"whiff":
			_outside_word(m, "whiff", REFUSE_SECONDS)
		"hit":
			_outside_word(m, "landed", REFUSE_SECONDS)


func _on_outside_hit(m: UiFighterModel, d: Dictionary) -> void:
	if str(d.get("source", "")) == "finisher":
		_outside_word(m, "broken", 2.5)
	else:
		_outside_word(m, "taken", REFUSE_SECONDS)


## A beam of the other fight is on this fighter's line (`beam_warn`, once, from the moment the line is his). It rides the beam answer alert as a phase of its own: only the edge line (thin, a 6-tick ramp in and out, RL-227)
## and a caption with the dodge; there is no timing (the sim sends no end), so it is held WARN_HOLD seconds and a second warning inside that only extends it. The side comes in the cue's `source` when the sim says it
## ("left" or "right": where the shooter is from this fighter); with none the line shows on both edges. A beam of this fight's own already on the alert keeps it. Read only.
const WARN_HOLD := 1.5
func _on_beam_warn(m: UiFighterModel, d: Dictionary) -> void:
	if m == null or m.ai:
		return
	var side: String = str(d.get("source", "")).to_lower()
	if side != "left" and side != "right":
		side = ""
	if not alert.is_empty() and str(alert.get("phase", "")) != "warn":
		return
	if not alert.is_empty() and int(alert.get("target", -1)) == m.slot:
		var ramp_left: float = float(alert["end_t"]) if alert.has("end_t") else 0.0
		alert.erase("end_t")
		if ramp_left > 0.0:
			alert["age"] = minf(float(alert["age"]), ALERT_RAMP - ramp_left)   # the line picks up where the ramp out had got to: no jump
		alert["until"] = float(alert["age"]) + WARN_HOLD
		if side != "":
			alert["side"] = side
		return
	alert = {"phase": "warn", "shooter": -1, "from": str(d.get("text", "")), "side": side, "target": m.slot, "level": 1, "dur": WARN_HOLD, "dodge_from": 0, "age": 0.0, "until": WARN_HOLD}


## The stick charge's stage (`stick_stage`: k the stage, n the count, source capped when it stopped rising at what the energy pays): a steady digit on the strike stick's glyph in the legend, for a person only, never on the foe's plate.
## Capped says No energy (a refusal word, the first three times). The release or a refusal clears it.
func _on_stage(m: UiFighterModel, d: Dictionary) -> void:
	if m == null or m.ai or not UiData.feature("charge_stages"):
		return
	var k: int = int(d.get("k", 0))
	var n: int = int(d.get("n", 0))
	if k <= 0 or n <= 0:
		_stage_clear(m)
		return
	if m.cstage == 0:
		m.cstage_beam = m.stance_kind == UiStance.ENERGY
	m.cstage = mini(k, n)
	m.cstage_of = n
	m.cstage_t = 0.0
	m.cstage_capped = str(d.get("source", "")) == "capped"
	if m.cstage_capped:
		_refusal(m, "no_energy")


func _stage_clear(m: UiFighterModel) -> void:
	if m == null:
		return
	m.cstage = 0
	m.cstage_of = 0
	m.cstage_capped = false


## The match-over card's line naming who won: a 2v2's winning team ("A and B win"), else the one who struck the last blow ("A wins"), "" while there is no winner.
## A team slot with no model (a host with fewer plates) is left out; a team of one reads as a single winner.
func win_line() -> String:
	var names: Array = []
	for w in winners:
		var wi: int = int(w)
		if wi >= 0 and wi < models.size() and str(models[wi].name) != "":
			names.append(str(models[wi].name))
	if names.size() >= 2:
		return UiData.fmt("prompt.over_wins_team", {"a": names[0], "b": names[1]})
	if names.size() == 1:
		return UiData.fmt("prompt.over_wins", {"name": names[0]})
	if winner >= 0 and winner < models.size():
		return UiData.fmt("prompt.over_wins", {"name": models[winner].name})
	return ""


## A line for the legend to say for a moment (beam_teach). The legend shows while it is up and puts it in a row with the glyphs of `acts`.
func _teach(m: UiFighterModel, text: String, acts: Array, secs: float, hold: float = 0.0, force: bool = false) -> bool:
	if m.teach_hold > 0.0 and m.teach != "" and not force:
		return false   # a line that must stay up its time (the behind-you hint) is not replaced: the other waits, and a caller that counts its showing counts it only on true
	m.teach = text
	m.teach_acts = acts
	m.teach_left = secs
	m.teach_hold = hold
	return true


## Pile-On's teaching for the juggle, the slam and the beam (GD rulings-2026-12-20 sections 2 and 5), each only while its switch is on. Said to the person it is about, a few times and then not again.
## Encounter's three cues keep the broken BODY as `actor`; the player who did it is `attacker` (0 or 1, -1 when nobody did: a rebound, a bowled body, the cap's fall).
const JUGGLE_SHOWN := 2
const SLAM_SHOWN := 3
const PILE_BEAM_SHOWN := 2
const PILE_CHARGE_SHOWN := 2


func _pile_human(slot: int) -> UiFighterModel:
	if not UiData.feature("pile_on_teaching") or slot < 0 or slot >= mini(2, models.size()) or models[slot].ai:
		return null
	return models[slot]


func _pile_line(m: UiFighterModel, path: String) -> String:
	return str(line_for.call(m, path)) if line_for.is_valid() else UiData.t(path)


## Show a line under a count in the player's file; counted only if the row was free to show it.
func _pile_teach(m: UiFighterModel, path: String, acts: Array, key: String, limit: int) -> bool:
	var n: int = int(UiPrefs.get_value(key, 0))
	var line: String = _pile_line(m, path)
	if m.teach == line and m.teach_left > 0.0:
		return false   # still up: a quick run of blows is one showing, not several
	if n >= limit or not _teach(m, line, acts, 3.0):
		return false
	UiPrefs.set_value(key, n + 1)
	return true


## `horde_break`: a body this player broke open is flying, and can be hit again.
func _on_pile_break(slot: int) -> void:
	var m: UiFighterModel = _pile_human(slot)
	if m != null and UiData.horde_switch("juggle"):
		_pile_teach(m, "prompt.horde_teach_juggle", ["light", "heavy"], "taught_juggle_n", JUGGLE_SHOWN)


## `horde_juggle`: they have hit one again, so they know that; until they have finished one, how to. With the aimed finish on (GD §2a) the words say the stick picks the way, and keep their own count, so someone who
## learned the slam before is still told.
func _on_pile_juggle(slot: int) -> void:
	var m: UiFighterModel = _pile_human(slot)
	if m == null or not UiData.horde_switch("juggle"):
		return
	if int(UiPrefs.get_value("taught_juggle_n", 0)) < JUGGLE_SHOWN:
		UiPrefs.set_value("taught_juggle_n", JUGGLE_SHOWN)
	var known: String = _finish_known()
	if not UiPrefs.get_bool(known):
		_pile_teach(m, _finish_line(), ["signature"], known + "_n", SLAM_SHOWN)


func _finish_line() -> String:
	return "prompt.horde_teach_finish" if UiData.horde_switch("finish") else "prompt.horde_teach_slam"


func _finish_known() -> String:
	return "taught_juggle_finish" if UiData.horde_switch("finish") else "taught_juggle_slam"


## `horde_slam`, or `horde_finish` (an aimed finish that is not the spike), for the player who did it: they know it now, and the line goes if it is up.
func _on_pile_finish(slot: int) -> void:
	var m: UiFighterModel = _pile_human(slot)
	if m == null:
		return
	UiPrefs.set_bool(_finish_known(), true)
	if m.teach == _pile_line(m, _finish_line()):
		m.teach = ""
		m.teach_left = 0.0


## From the fourth wave (the beam's line has the second and third), how to charge a blow; never to a player who has already charged one.
func _on_pile_charge_wave(wave: int) -> void:
	if wave < 4 or not UiData.horde_switch("charge") or UiPrefs.get_bool("taught_pile_charge"):
		return
	for slot in range(mini(2, models.size())):
		var m: UiFighterModel = _pile_human(slot)
		if m != null:
			_pile_teach(m, "prompt.horde_teach_charge", ["signature", "strike"], "taught_pile_charge_n", PILE_CHARGE_SHOWN)


## `horde_charge` "start" (the player who is holding a blow): they know it now, and the line goes if it is up.
func _on_pile_charge(slot: int) -> void:
	var m: UiFighterModel = _pile_human(slot)
	if m == null:
		return
	UiPrefs.set_bool("taught_pile_charge", true)
	if m.teach == _pile_line(m, "prompt.horde_teach_charge"):
		m.teach = ""
		m.teach_left = 0.0


## From the second wave, once the beam reaches the pack.
func _on_pile_beam_wave(wave: int) -> void:
	if wave < 2 or not UiData.horde_switch("beams"):
		return
	for slot in range(mini(2, models.size())):
		var m: UiFighterModel = _pile_human(slot)
		if m != null:
			_pile_teach(m, "prompt.horde_teach_beam", ["mode", "strike"], "taught_pile_beam_n", PILE_BEAM_SHOWN)


## A plain line in the legend's teaching row for a moment (the HUD's own confirmations: a report saved). Read only for the sim.
func say(m: UiFighterModel, text: String, secs: float) -> void:
	_teach(m, text, [], secs)


## The K.O. words as the sim says them (sim/core/damage.gd), for a PC whose run of the tick never got them or got another name.
static func _ko_words(who: String) -> String:
	return "K.O.  %s WINS" % who


## How the match stands, from the sim's own state (UiSimBridge, every patch). The events that carry an end (ko, the K.O. banner, horde_over) are drawn from a tick's first run only (net/session.gd), so over a network an
## end the first run had can be taken back, and one that only the corrected run has sends nothing. This makes the HUD say what the state says, both ways. A no-contest has no K.O. and is left as its cue set it.
## `r`: ended (SimCore.ended), winner (a starting slot, -1), winners (2v2's), ko (slots knocked out), out (2v2 slots out while their team fights on), name (the winner's roster name, for the K.O. words),
## and in a horde run horde_end ("", cleared, down or time) and horde_down (the two seats).
func set_result(r: Dictionary) -> void:
	if no_contest or models.is_empty():
		return
	var over: bool = bool(r.get("ended", false))
	match_over = over
	own_ko = over and bool(r.get("own", false))
	own_flying = own_ko and bool(r.get("flying", false))
	winner = int(r.get("winner", -1))
	if over:
		if UiData.feature("cross_end"):
			winners = []   # every time: an end can be corrected to another end, with another winner
			for w in (r.get("winners", []) as Array):
				winners.append(int(w))
		var who: String = str(r.get("name", ""))
		if who != "" and bool(banner.get("ko", false)) and str(banner.get("text", "")) != UiData.banner(_ko_words(who)).to_upper():
			banner = {}
			_ko_worded = false   # the words name the other one: they are raised again below
	else:
		winners = []
		_ko_worded = false
		if bool(banner.get("ko", false)):
			banner = {}   # the K.O. was taken back: its words go, in one cut
		if cinematic_kind == "ko":
			cinematic_left = 0.0
			cinematic_kind = ""
			for mm in models:
				mm.cinematic = ""
	var down: Array = r.get("ko", [])
	var outs: Array = r.get("out", [])
	for i in range(models.size()):
		var m: UiFighterModel = models[i]
		m.ko = down.has(i)
		var now_out: bool = outs.has(i)
		if m.out and not now_out and m.teach == UiData.t("prompt.cross_out"):
			m.teach = ""
			m.teach_left = 0.0
		elif now_out and not m.out and not m.ai:
			_teach(m, UiData.t("prompt.cross_out"), [], 3600.0, 0.0, true)
		m.out = now_out
	if not horde.is_empty() and r.has("horde_end"):
		horde["end"] = str(r["horde_end"])
		if int(r.get("wave", 0)) > 0:
			horde["wave"] = int(r["wave"])
		var fell: Array = r.get("horde_down", [])
		for s in range(mini(2, fell.size())):
			(horde["down"] as Dictionary)[s] = bool(fell[s])
	if over and horde.is_empty() and not _ko_worded and str(r.get("name", "")) != "":
		consume({"type": "banner", "text": _ko_words(str(r["name"])), "col": "#ffd45a", "dur": 4.0})


## A horde run's cues that UI reads (Simulation's horde-first-size, docs/ui/horde-ui.md): horde_wave (text the wave, shown as a banner), horde_down and horde_up (a player down, and on their feet again at a cleared wave), horde_over (text cleared, down or time: the run is over, the result card is next). The other horde cues are for the picture and the sound. Read only.
func _on_horde(ck: String, d: Dictionary, actor: int) -> void:
	_horde_open()
	match ck:
		"horde_break":
			_on_pile_break(int(d.get("attacker", -1)))
		"horde_juggle":
			_on_pile_juggle(int(d.get("attacker", -1)))
		"horde_slam":
			_on_pile_finish(int(d.get("attacker", -1)))
		"horde_finish":
			if str(d.get("source", "")) in ["B", "stick"]:   # chosen: a finish the juggle's cap forced on an ordinary blow, or a shot's, teaches nothing
				_on_pile_finish(int(d.get("attacker", -1)))
		"horde_charge":
			if str(d.get("text", "")) == "start":
				_on_pile_charge(actor)
			elif UiData.feature("full_sign") and str(d.get("text", "")) in ["release", "spoiled"]:
				_stage_clear(model(actor))
		"horde_wave":
			horde["wave"] = int(str(d.get("text", "0")))
			_on_pile_beam_wave(int(horde["wave"]))
			_on_pile_charge_wave(int(horde["wave"]))
			var total: int = wave_total(int(horde["wave"]))
			var words: String = UiData.t("prompt.horde_last") if int(horde["wave"]) >= total else UiData.fmt("prompt.horde_wave", {"n": int(horde["wave"]), "total": total})
			banner_cut = {}
			banner = {"text": words, "col": UiLook.INK, "dur": 2.4, "age": 0.0, "cover": true, "hs": 0}   # Pile-On's one banner that gives way to a body (docs/ui/horde-ui.md)
		"horde_rest":
			# A wave is cleared and the breather starts (the last wave ends the run instead and has no rest): one banner in the wave banner's place and rules, so the quiet reads as a pause and not a stall.
			var cleared: int = str(d.get("text", "0")).to_int()
			if cleared > 0 and cleared < wave_total(cleared):
				banner_cut = {}
				banner = {"text": UiData.fmt("prompt.horde_wave_cleared", {"n": cleared}), "col": UiLook.INK, "dur": 2.4, "age": 0.0, "cover": true, "hs": 0}
		"horde_wind":
			# A pack body winds up a swing; "behind" says it comes from behind. The first BEHIND_TAUGHT of a run say what to do, in the legend's teaching row of the seat it is aimed at (text P1 or P2).
			if str(d.get("source", "")) == "behind":
				swing_behind[int(d.get("actor", -1))] = t_now + BEHIND_SECONDS
			if str(d.get("source", "")) == "behind" and UiData.feature("pile_on_teaching"):
				var seat: int = str(d.get("text", "")).substr(1).to_int() - 1
				if seat >= 0 and seat < models.size() and seat < 2 and not models[seat].ai and int(_behind_n[seat]) < BEHIND_TAUGHT and not bool(_behind_pending[seat]):
					# It holds the row for its whole time (BEHIND_SECONDS) against every other line, and counts as taught only once it has been up BEHIND_COUNTS_AFTER (Legal RL-413: still for a second or more).
					if _teach(models[seat], UiData.t("prompt.horde_behind_hint"), ["dodge", "guard"], BEHIND_SECONDS, BEHIND_SECONDS):
						_behind_pending[seat] = true
						_behind_up[seat] = 0.0
		"horde_carry":
			var from: int = str(d.get("text", "")).to_int()
			if not _carried:
				_carry(from, actor)   # a host that hands the events one at a time
			if from >= 2 and from < SimHorde.placeEnd() and SimHorde.isFlight(actor):
				var held: Dictionary = horde["pack"]
				held.erase(from)   # the place is empty until its next body arrives
				held[actor] = 2    # the felled body is still flying; its landing takes it away
		"horde_arrive":
			if actor >= 2:
				(horde["pack"] as Dictionary)[actor] = 1   # a pack body comes into the fight
		"horde_fall":
			if actor >= 2:
				var pk: Dictionary = horde["pack"]
				var how_f: String = str(d.get("text", ""))
				if how_f == "dropped" or (how_f == "sent" and int(pk.get(actor, 0)) == 2):
					pk.erase(actor)   # dropped where it stood, or a sent body has landed: the place goes away
				else:
					pk[actor] = 2   # sent or launched: still flying, so still in the picture
		"horde_down":
			if actor >= 0:
				(horde["down"] as Dictionary)[actor] = true
		"horde_up":
			if actor >= 0:
				(horde["down"] as Dictionary)[actor] = false
		"horde_over":
			var how: String = str(d.get("text", ""))
			if ["cleared", "down", "time"].has(how):
				horde["end"] = how
				match_over = true   # no one is knocked out: the result card is the next screen


func _horde_open() -> void:
	if horde.is_empty():
		horde = {"wave": 0, "present": {0: true}, "pack": {}, "down": {}, "end": ""}
		_behind_n = [0, 0]
		_behind_pending = [false, false]
		swing_behind = {}


## Which of a horde run's bodies are in it, by slot (the two seats, then the pack's places and flight slots), from the sim's own state (UiSimBridge, every patch). Cues mark only changes, so a run that starts with both players in sends
## none for them, and a HUD that missed one (a rollback, a late join) would stay wrong. Fewer entries than slots leaves the rest as it was.
func set_horde_in(in_run: Array) -> void:
	_horde_open()
	var present: Dictionary = horde["present"]
	var pack: Dictionary = horde["pack"]
	for i in range(in_run.size()):
		if i < 2:
			present[i] = bool(in_run[i])
		elif not bool(in_run[i]):
			pack.erase(i)
		elif not pack.has(i):
			pack[i] = 1


## A horde match's slot with nobody in it: a seat nobody plays (or a player let go), a pack place between its bodies, or a free flight slot. Such a body is parked far above the fight, so it has no plate, no legend, no pointer and no edge marker. False in every other match.
## Whether the banner's words are being held back for a player's body (not drawn, clock waiting).
## Whether the banner's slot is taken: a banner is up, or a body cut one short and is still there (nothing else is drawn in the slot meanwhile).
func banner_slot_held() -> bool:
	return not banner.is_empty() or not banner_cut.is_empty()


func banner_hidden() -> bool:
	return not banner.is_empty() and int(banner.get("hs", 0)) == 1


func horde_away(slot: int) -> bool:
	if horde.is_empty():
		return false
	if slot < 2:
		return not bool((horde["present"] as Dictionary).get(slot, false))
	return not (horde["pack"] as Dictionary).has(slot)


## The run's count of waves, never less than the wave it is on.
func wave_total(at_least: int = 0) -> int:
	return maxi(horde_total if horde_total > 0 else UiData.horde_waves(), at_least)


## "Waves cleared: 3 of 6" for a run that has ended, or "" (the host's Waves row's build only).
func horde_waves_line() -> String:
	var end: String = str(horde.get("end", ""))
	if end == "" or not UiData.host_waves():
		return ""
	var at: int = int(horde.get("wave", 0))
	var total: int = wave_total(at)
	return UiData.fmt("prompt.over_waves", {"n": total if end == "cleared" else maxi(at - 1, 0), "total": total})


## The result card's headline for a horde run that has ended, or "".
func horde_head() -> String:
	var total: int = wave_total(int(horde.get("wave", 0)))
	match str(horde.get("end", "")):
		"cleared":
			return UiData.fmt("prompt.horde_cleared", {"total": total})
		"down":
			return UiData.fmt("prompt.horde_down", {"n": int(horde.get("wave", 0))})
		"time":
			return UiData.t("prompt.horde_time")
	return ""


## The one line under it: alone or together, whether a partner was down at the end (named, and sharing the win), and for the backstop that the run ends there.
func horde_line() -> String:
	var present: Dictionary = horde.get("present", {})
	var down: Dictionary = horde.get("down", {})
	var seats: Array = []
	for k in present:
		if bool(present[k]):
			seats.append(int(k))
	var total: int = wave_total(int(horde.get("wave", 0)))
	match str(horde.get("end", "")):
		"cleared":
			if seats.size() >= 2:
				for sl in seats:
					if bool(down.get(sl, false)):
						var nm: String = str(models[sl].name) if sl >= 0 and sl < models.size() else ""
						return UiData.fmt("prompt.horde_cleared_partner", {"name": nm})
				return UiData.fmt("prompt.horde_cleared_together", {"words": UiHorde.number_word(total)})
			return UiData.fmt("prompt.horde_cleared_alone", {"words": UiHorde.number_word(total)})
		"down":
			if seats.size() >= 2:
				return UiData.fmt("prompt.horde_down_both", {"n": int(horde.get("wave", 0))})
			return UiData.t("prompt.horde_down_alone")
		"time":
			return UiData.t("prompt.horde_time_line")
	return ""


## The beam answer alert's two cues. `beam_charge` text start or end: the shooter (`actor`) gathers a beam at the target, a warning and not the window. `beam_window` text start or end: the beam has left
## his hand; `n` is the ticks until the front arrives, `k` the beam's level (0 the snap, 1 to 3 the levels, 4 the signature), `amount` the ticks before arrival the dodge opens (14 by default; Encounter's cue has no `dodge_from` field). The window
## closes at arrival, so `end` clears it at once. Read only: nothing here writes the sim.
const ALERT_DODGE_FROM := 14
## The HUD's line for a term that names buttons, in a fighter's own words (the keyboard's keys): func(model, path) -> String. Unset, the controller line.
var line_for: Callable = Callable()
var horde_total: int = 0   # this run's own count of waves, as the sim has it (UiSimBridge); 0: the data's list
const ALERT_RAMP := 6.0 / 60.0   # RL-227: the screen-edge line ramps in and out over at least 6 ticks
func _on_alert_cue(kind: String, d: Dictionary) -> void:
	var start: bool = str(d.get("text", "start")).to_lower() != "end"
	if not start:
		# The end closes the alert of the player it names: with two alerts up (one each), the other one stays.
		var who: int = int(d.get("target", -1))
		var e: Dictionary = alert
		if who >= 0 and not alert.is_empty() and int(alert["target"]) != who:
			e = alert_other if not alert_other.is_empty() and int(alert_other["target"]) == who else {}
		if (kind == "beam_window" or str(e.get("phase", "")) == "charge") and not e.is_empty():
			e["end_t"] = 0.0   # the window closed (the front arrived or it was answered), or the gathering stopped: the caption goes at once, the edge line ramps out over ALERT_RAMP (Legal's RL-227)
		return
	if kind == "beam_window" and UiData.feature("beam_teach"):
		var shooter: UiFighterModel = model(int(d.get("actor", 0)))
		var target: UiFighterModel = model(int(d.get("target", 1)))
		if shooter != null and not shooter.ai:
			UiPrefs.set_bool("taught_beam", true)   # a beam has been fired by a person: the 45 s reminder is gone for good
		elif shooter != null and shooter.ai and target != null and not target.ai and not UiPrefs.get_bool("taught_fire_back"):
			_teach(target, str(line_for.call(target, "prompt.teach_fire_back")) if line_for.is_valid() else UiData.t("prompt.teach_fire_back"), ["mode", "strike"], 4.0)   # the computer's first beam teaches the answer, once
			UiPrefs.set_bool("taught_fire_back", true)
	var tg: int = int(d.get("target", 1))
	if not alert.is_empty() and int(alert["target"]) != tg:
		alert_other = alert   # the other player's warning stays theirs
	elif not alert_other.is_empty() and int(alert_other["target"]) == tg:
		alert_other = {}
	alert = {"phase": "window" if kind == "beam_window" else "charge", "shooter": int(d.get("actor", 0)), "target": tg, "level": int(d.get("k", 1)),
		"dur": maxf(float(d.get("n", 30)), 1.0) / 60.0, "dodge_from": int(d.get("amount", ALERT_DODGE_FROM)) if float(d.get("amount", 0.0)) > 0.0 else ALERT_DODGE_FROM, "age": 0.0}


## The beam struggle's five cues (docs/director/pending/beam-struggle/README.md): `beam_struggle` text start (actor the beam's owner, target the other, `n` the tick it ends by at the latest),
## `beam_pulse` (`k` the pulse, `n` its tick), `beam_surge` (text surge or sharp), `beam_stray`, and `beam_end` (text overwhelmed, detonate or time; `x` the point). The meeting point itself
## comes each tick from the bridge (`set_clash_mid`). Read-only: nothing here writes the sim.
func _on_tug_cue(kind: String, d: Dictionary) -> void:
	if kind == "beam_struggle":
		struggle_n += 1
		_struggle_teach_on(int(d.get("actor", 0)), int(d.get("target", 1)))
		_cap(UiData.t("prompt.cap_struggle_pulse" if UiData.beam_trial() else "prompt.cap_struggle"), -1.0)
		tug = {"a": int(d.get("actor", 0)), "d": int(d.get("target", 1)), "end_n": int(d.get("n", 0)), "k": 0, "pulse_t": 99.0, "age": 0.0, "mid": 0.5, "marks": [], "end": "", "end_t": 0.0}
		return
	if tug.is_empty():
		tug = {"a": int(d.get("actor", 0)), "d": 1 - int(d.get("actor", 0)), "end_n": 0, "k": 0, "pulse_t": 99.0, "age": 0.0, "mid": 0.5, "marks": [], "end": "", "end_t": 0.0}
	match kind:
		"beam_pulse":
			tug["k"] = int(d.get("k", 0))
			tug["pulse_t"] = 0.0
			if UiData.beam_trial() and str(d.get("text", "")) != "countin":
				_struggle_practice_over()
			for bm in models:
				if not bm.beat_rows.is_empty():
					bm.beat_hold = BEAT_HOLD_NEAR if bm.beat_gap_t < BEAT_NEAR else BEAT_LIT   # the beat: the glyphs are ringed; with the last beat under 0.5 s ago the ring stays lit across beats (no more than two changes a second)
					bm.beat_gap_t = 0.0
		"beam_surge", "beam_stray":
			if kind == "beam_surge" and str(d.get("text", "")) == "countin":
				_struggle_count_in(int(d.get("actor", 0)), int(d.get("k", 0)))   # the trial's practice pulses: told whether the press was on one; no mark, no knock
				return
			if kind == "beam_stray":
				var sm: UiFighterModel = model(int(d.get("actor", 0)))
				if sm != null and not sm.beat_rows.is_empty() and UiData.feature("struggle_teach"):
					_refusal(sm, "off_beat")   # a press off the beat, in the first three struggles: "Off the beat" (the first three times)
			var marks: Array = tug["marks"]
			marks.append({"slot": int(d.get("actor", 0)), "kind": ("stray" if kind == "beam_stray" else ("sharp" if str(d.get("text", "")) == "sharp" else "surge")), "age": 0.0})
			if marks.size() > 8:
				marks.pop_front()
		"beam_close":
			for bm in models:
				bm.beat_rows = []   # pushing has closed: nothing pressed counts from here to the blast, so nothing asks for a press (Combat)
				bm.trial_push = ""
			_cap("", 0.0)
		"beam_end":
			for bm in models:
				bm.beat_rows = []
				bm.trial_push = ""
			_cap("", 0.0)
			tug["end"] = str(d.get("text", "time"))
			tug["end_t"] = 0.0
			tug["winner"] = int(d.get("actor", -1))   # who is left standing (-1: they detonated, and both are thrown): the control list stays away from the other for the first second
			if d.has("x"):
				tug["mid"] = clampf(float(d["x"]), 0.0, 1.0)


## struggle_teach: in the first STRUGGLE_TEACH_N beam struggles of a match, each person in it gets the rows that say what to press on the beat in the legend (the edge, never over a fighter):
## the player's own mode (the option struggle_push, per player): the strike stick's flick toward the foe (stick, the default) or X, Y and B (face).
const STRUGGLE_TEACH_N := 3
const BEAT_LIT := 0.25        # seconds the ring is wanted after a lone beat
const BEAT_NEAR := 0.5        # a beat this close after the last: the ring stays lit across them
const BEAT_HOLD_NEAR := 0.6   # and is held this long after each, past the next beat


func _struggle_teach_on(a: int, d: int) -> void:
	if not UiData.feature("struggle_teach") or (struggle_n > STRUGGLE_TEACH_N and not UiData.beam_trial()):   # the beam trial: every struggle has the count-in practice prompt
		return
	for s in [a, d]:
		var m: UiFighterModel = model(int(s))
		if m == null or m.ai:
			continue
		var rows: Array = []
		m.beat_stage = 0
		if UiData.beam_trial():
			rows = _struggle_trial_rows(m.trial_push if m.trial_push != "" else m.push_mode)
		elif m.push_mode == "face":
			rows.append({"acts": ["light", "heavy", "signature"], "label": UiData.t("prompt.struggle_buttons")})
		else:
			rows.append({"acts": ["strike"], "label": UiData.t("prompt.struggle_stick")})   # the right stick (the default)
		m.beat_rows = rows
		m.beat_gap_t = 99.0
		m.beat_hold = 0.0


## The beam trial's practice prompt (the legend, at each person's own edge): what to hold, and what to do on a pulse, with the first two pulses named as practice.
## A face-button player holds X, Y or B to push and presses on the pulse.
func _struggle_trial_rows(push_mode: String) -> Array:
	if push_mode == "face":
		return [{"acts": ["light", "heavy", "signature"], "label": UiData.t("prompt.struggle_hold_button")},
			{"acts": ["light", "heavy", "signature"], "label": UiData.t("prompt.struggle_press_practice"), "after": UiData.t("prompt.struggle_press")}]
	return [{"acts": ["strike"], "label": UiData.t("prompt.struggle_hold")},
		{"acts": ["strike"], "label": UiData.t("prompt.struggle_flick_practice"), "after": UiData.t("prompt.struggle_flick")}]


## The push_mode cue: how this fighter pushes in this struggle. It may come before the struggle's own cue or just after; rows already up are redone, keeping the count-in's stage.
func _on_push_mode(m: UiFighterModel, mode: String) -> void:
	if m == null or (mode != "stick" and mode != "face"):
		return
	m.trial_push = mode
	if m.ai or m.beat_rows.is_empty():
		return
	var rows: Array = _struggle_trial_rows(mode)
	if m.beat_stage == 1:
		for row in rows:
			if row.has("after"):
				row["label"] = row["after"]
	m.beat_rows = rows


## The count-in is over: in the match's first three struggles the practice wording gives way to the plain one; after those the prompt goes with the count-in.
func _struggle_practice_over() -> void:
	for m in models:
		if m.beat_stage == 0 and not m.beat_rows.is_empty():
			if struggle_n > STRUGGLE_TEACH_N:
				m.beat_rows = []
				continue
			for row in m.beat_rows:
				if row.has("after"):
					row["label"] = row["after"]
			m.beat_stage = 1


## A press during the count-in (beam_surge, text countin; k the pulse it was on, 0 for none): the person is told, in the legend's teaching line.
func _struggle_count_in(slot: int, k: int) -> void:
	var m: UiFighterModel = model(slot)
	if m == null or m.ai or not UiData.beam_trial():
		return
	_teach(m, UiData.t("prompt.struggle_on_time" if k > 0 else "prompt.refuse_off_beat"), [], REFUSE_SECONDS)


## The meeting point of the beams, 0 at the first fighter's hands to 1 at the second's, from the bridge each tick (-1: none).
func set_clash_mid(v: float) -> void:
	if tug.is_empty() or v < 0.0 or str(tug["end"]) != "":
		return
	tug["mid"] = clampf(v, 0.0, 1.0)


func show_launch_hint(text: String) -> void:
	hint = {"id": "launch", "key": "launch", "text": text, "kind": "hint", "age": 0.0, "plain": true}


## The brawl's miss cue: the swinger is the actor, the rival the target; `n` the ticks he is open. OPEN on the swinger's plate, and the target's medium glyph lit for as long.
func _on_miss(m: UiFighterModel, d: Dictionary) -> void:
	var secs: float = clampf(float(d.get("n", 20)), 1.0, 90.0) / 60.0
	if m != null:
		m.open_left = secs
	var tm: UiFighterModel = model(int(d.get("target", -1)))
	if tm != null:
		tm.punish_left = secs


func _set_weight(m: UiFighterModel, w: String) -> void:
	m.weight = w
	if w == "light":
		m.weight_fallback_t = 99.0


## The signature intent's life: queued, funded (45 Charge reached, the 180-tick cap starts), then fired, cancelled, expired or fallen back.
func _sig_state(m: UiFighterModel, state: String) -> void:
	match state:
		"queued":
			m.sig_queued = true
			m.sig_funded = m.charge >= m.sig_cost
			m.sig_cap_t = 0.0
		"funded":
			m.sig_queued = true
			m.sig_funded = true
			m.sig_cap_t = 0.0
		"fired", "cancelled", "expired", "fallback":
			m.sig_queued = false
			m.sig_funded = false
			m.sig_cap_t = 0.0
			m.sig_note = state
			m.sig_note_t = 0.0


func _set_stance(m: UiFighterModel, v) -> void:
	var idx: int = int(v)
	if v is String:
		idx = maxi(0, UiPlate.STANCE_IDS.find(str(v)))
	idx = clampi(idx, 0, 3)
	if idx != m.stance:
		m.stance = idx
		m.stance_prompt_t = 0.0
		m.stance_flash_t = 0.0


## The three pulses of the finisher struggle reveal a result the sim has already drawn (Game Design: state-resolved). `n` is 1 to 3 and
## `state` is holding or slipping. The rings still close on their beats; a pulse only marks its own ring.
func _on_pulse(d: Dictionary) -> void:
	if struggle.is_empty():
		_on_struggle_open({"actor": int(d.get("actor", -1))})
	var n: int = clampi(int(d.get("n", 1)), 1, 3)
	var beat: int = int(STRUGGLE_BEATS[n + 1])   # 18, 36, 54
	var st: String = str(d.get("state", ""))
	if not struggle["res"].has(beat) or (st != "holding" and st != "slipping"):
		return
	struggle["res"][beat] = "hit" if st == "holding" else "miss"
	struggle["last"] = st


func _step_struggle(dt: float) -> void:
	if struggle.is_empty():
		return
	struggle["t"] = float(struggle["t"]) + dt
	var now: float = float(struggle["t"]) / TICK
	var end_t: float = float(struggle["end_t"])
	if (end_t >= 0.0 and float(struggle["t"]) - end_t > 0.5) or now > float(struggle["resolve"]) + 30.0:
		struggle = {}


func _on_beat(d: Dictionary) -> void:
	var id: String = str(d.get("id", ""))
	if id == "":
		return
	var st: String = str(d.get("state", "start"))
	beats[id] = st
	# A beat that ticks over clears its own open hint (the done line, if any, replaces it), unless the player keeps hints up.
	if (st == "done" or st == "skipped") and not hint.is_empty() and str(hint["id"]) == id and str(hint["kind"]) != "done" and not keep_hints:
		hint = {}


## A hint line: `text_key` is "b3.hint", "b3.alt0", "b3.nudge" or "b3.done" (looked up in ui/data/reads.json, Narrative's lines), or
## the event may carry `text`. An empty key clears the line.
func _on_hint(d: Dictionary) -> void:
	var key: String = str(d.get("text_key", ""))
	var text: String = str(d.get("text", "")) if d.has("text") else UiData.hint_text(key)
	if text == "" and key == "":
		hint = {}
		return
	if text == "":
		return
	var id: String = str(d.get("id", key.get_slice(".", 0)))
	var suffix: String = key.get_slice(".", 1)
	var kind: String = "nudge" if suffix == "nudge" else ("done" if suffix == "done" else "hint")
	hint = {"id": id, "key": key, "text": text, "kind": kind, "age": 0.0}


## The hint line's opacity: it rises in 0.25 s, a hint dims to 60% after ten seconds so it does not nag (a nudge does not; nor do
## hints with keep_hints on), and a done line fades over its last half second of 2.6 s.
func hint_alpha() -> float:
	if hint.is_empty():
		return 0.0
	var age: float = float(hint["age"])
	var a: float = 1.0 if reduced_motion else clampf(age / 0.25, 0.0, 1.0)
	match str(hint["kind"]):
		"hint":
			if not keep_hints and age > 10.0:
				a *= 0.6
		"done":
			if not keep_hints:
				a *= clampf((2.6 - age) / 0.5, 0.0, 1.0)
	return a


func _on_window(m: UiFighterModel, d: Dictionary) -> void:
	if m == null:
		return
	var kind: String = _kind(d, "parry")
	var ticks: int = int(d.get("dur_ticks", 0))
	var dur: float = float(ticks) / 60.0 if ticks > 0 else _dur(d, 0.33 if kind == "parry" else 0.6)
	if kind == "parry":
		m.parry_t = 0.0
		m.parry_dur = dur
	else:
		m.chain_t = 0.0
		m.chain_dur = dur
		var n: int = int(d.get("n", 0))
		if n > 0:
			m.chain_n = n


## The kinds of respected cinematic in which the surge owns the fighter and the crown stays down (Art, marked-aura.md).
const TRANSFORM_KINDS: Array = ["transformation", "revision"]


## True while a transformation cinematic runs: no crown pops, and any crown showing fades out in 0.1 s.
func crown_locked() -> bool:
	return cinematic_left > 0.0 and TRANSFORM_KINDS.has(cinematic_kind)


## Pop a fighter's crown, unless a transformation cinematic holds it down.
func _pop(m: UiFighterModel, hold: float) -> void:
	if m != null and not crown_locked():
		m.pop(hold)


## For Rendering's flash arbitration (Art: never a flash and a crown up together): is this fighter's crown up, that is
## popped or fading out? `crown_always` (an accessibility option) keeps it up, so no flash then.
func crown_up(actor: int) -> bool:
	var m: UiFighterModel = model(actor)
	if m == null:
		return false
	if crown_locked():
		return false
	return m.crown_hold > 0.0 or m.crown_a > 0.02


## The sim's FxEvent objects carry every field with a default (dur 0.0, kind ""), so an unset value must read as absent.
static func _dur(d: Dictionary, default: float) -> float:
	var v: float = float(d.get("dur", 0.0))
	return v if v > 0.0 else default


static func _kind(d: Dictionary, default: String) -> String:
	var k: String = str(d.get("kind", ""))
	return k if k != "" else default


func _cinematic(slot: int, kind: String, dur: float) -> void:
	cinematic_left = maxf(cinematic_left, dur)
	cinematic_kind = kind
	var m: UiFighterModel = model(slot)
	if m != null:
		m.cinematic = kind


func _on_bark(d: Dictionary) -> void:
	var b := Bark.new()
	var spk = d.get("speaker", 0)
	b.fighter = not (spk is String and not (spk as String).is_valid_int())   # "crowd" or "narrator" is not a fighter
	b.slot = clampi(int(spk) if b.fighter else 0, 0, maxi(0, models.size() - 1))
	b.kind = str(d.get("kind", "line"))
	b.text = str(d.get("text", ""))
	b.cues = d.get("cues", []) if d.get("cues", []) is Array else []
	b.setpiece = bool(d.get("setpiece", false))
	# Narrative's display styles (dialogue-director.md): caption, thought or shout; a thought is an inner line.
	var disp = d.get("display", "")
	var style: String = str(disp.get("style", "")) if disp is Dictionary else str(disp)
	if style == "" and str(d.get("kind", "")) == "thought":
		style = "thought"
	b.style = style if style in ["caption", "thought", "shout"] else "caption"
	b.priority = int(d.get("priority", 3 if b.setpiece else (1 if b.style == "thought" else 2)))
	if b.text == "":
		return
	b.reveal_time = UiBarkTiming.reveal_total(b.text, _intensity_of(b))
	var hold: float = clampf(0.9 + 0.035 * b.text.length(), UiLook.BARK_MIN, UiLook.BARK_MAX)
	if d.has("dur"):
		hold = float(d["dur"])
	elif disp is Dictionary and disp.has("dur_s"):
		hold = float(disp["dur_s"])
	if b.setpiece:
		hold = clampf(hold, 3.0, UiLook.BARK_SETPIECE_MAX)
	b.dur = hold
	# In a respected cinematic only set pieces and up speak (line-system.md: silence is a feature).
	if mode == Mode.CINEMATIC and b.priority < 3:
		stats["barks_suppressed"] += 1
		return
	# A fighter speaks one line at a time: a higher priority cuts a lower one, an equal or lower one waits.
	for v in barks:
		if v.slot == b.slot:
			if b.priority > v.priority:
				barks.erase(v)
				stats["barks_cut"] += 1
				break
			else:
				for w in bark_wait:
					if w.slot == b.slot:
						bark_wait.erase(w)
						break
				bark_wait.append(b)
				return
	barks.append(b)
	stats["barks_shown"] += 1
	_decide_face(b)
	_trim_barks()


## Whether a bark that has just become visible gets a face cut-in: by its level (UiFaces.level) and, for an ordinary line, the rate cap in
## fight time. The expression comes from its first cue.
func _decide_face(b: Bark) -> void:
	b.face = false
	var lv: String = UiFaces.level(b)
	if lv == "never":
		return
	if lv == "cap":
		var rate: Dictionary = UiFaces.data().get("rate", {})
		var win: float = float(rate.get("window_s", 60.0))
		var keep: Array = []
		for t in face_times:
			if float(t) > t_now - win:
				keep.append(t)
		face_times = keep
		if face_times.size() >= int(rate.get("per_minute", 6)):
			stats["faces_capped"] += 1
			return
		face_times.append(t_now)
	b.face = true
	b.face_expr = UiFaces.expression(b, model(b.slot))
	stats["faces_shown"] += 1


func _intensity_of(b: Bark) -> int:
	if b.cues.is_empty():
		return 1
	return int((b.cues[0] as Dictionary).get("intensity", 1))


func _trim_barks() -> void:
	var cap: int = UiLook.CAP_BARK_LINES[mode]
	while barks.size() > cap:
		# Drop the lowest priority, oldest first.
		var worst = barks[0]
		for v in barks:
			if v.priority < worst.priority or (v.priority == worst.priority and v.age > worst.age):
				worst = v
		barks.erase(worst)
		stats["barks_cut"] += 1


# --- Cards --------------------------------------------------------------------------------------------------------

func _card(slot: int, key: String, title: String, sub: String, region: String, stage: int, kind: String, priority: int) -> Card:
	# Merge with a card that is already showing or waiting for the same thing (a wound card upgrades in place).
	for c in cards:
		if c.slot == slot and c.key == key:
			c.title = title
			c.sub = sub
			c.stage = stage
			c.region = region
			c.priority = mini(c.priority, priority)
			c.age = 0.0
			c.life = _life_for(c.priority)
			c.fading = false
			stats["cards_merged"] += 1
			return c
	for c in waiting:
		if c.slot == slot and c.key == key:
			c.title = title
			c.sub = sub
			c.stage = stage
			c.region = region
			c.priority = mini(c.priority, priority)
			stats["cards_merged"] += 1
			return c
	# A toast (a bruise) is only worth a line when nothing else is showing on that side.
	if priority == PRIO_TOAST:
		var busy := false
		for c in cards:
			if c.slot == slot and not c.fading:
				busy = true
		if busy or UiLook.CAP_TOASTS[mode] <= 0:
			stats["toasts_skipped"] += 1
			return null
	var n := Card.new()
	n.slot = slot
	n.key = key
	n.title = title
	n.sub = sub
	n.region = region
	n.stage = stage
	n.kind = kind
	n.priority = priority
	n.life = _life_for(priority)
	waiting.append(n)
	return n


func _world(key: String, title: String) -> void:
	var c := Card.new()
	c.slot = -1
	c.key = key
	c.title = title
	c.kind = "world"
	c.priority = PRIO_BREAK
	c.life = 1.8
	c.shown = true
	world_card = c
	stats["cards_shown"] += 1


static func _life_for(priority: int) -> float:
	if priority == PRIO_BREAK:
		return UiLook.CARD_LIFE_BROKEN
	if priority == PRIO_TOAST:
		return UiLook.CARD_TOAST_LIFE
	return UiLook.CARD_LIFE


func cards_of(slot: int) -> Array:
	var out: Array = []
	for c in cards:
		if c.slot == slot:
			out.append(c)
	return out


func card_alpha(c: Card) -> float:
	var a: float = clampf(c.age / 0.08, 0.0, 1.0)
	var left: float = c.life - c.age
	if left < UiLook.CARD_FADE:
		a = minf(a, clampf(left / UiLook.CARD_FADE, 0.0, 1.0))
	return a


## One beam alert, a step older: {} once it is over.
func _age_alert(a: Dictionary, sdt: float) -> Dictionary:
	if a.is_empty():
		return a
	a["age"] = float(a["age"]) + sdt
	if a.has("end_t"):
		a["end_t"] = float(a["end_t"]) + sdt
		if float(a["end_t"]) >= ALERT_RAMP:
			return {}
	elif str(a["phase"]) == "warn":
		if float(a["age"]) >= float(a["until"]):
			a["end_t"] = 0.0   # a beam from the other fight has no end cue: the hold is up, and the line ramps out over ALERT_RAMP
	elif float(a["age"]) > (float(a["dur"]) + 0.5 if str(a["phase"]) == "window" else 6.0):
		return {}   # an end cue that never came: the alert does not stay drawn
	return a


# --- Time ---------------------------------------------------------------------------------------------------------

func advance(dt: float) -> void:
	frame_n += 1
	# A sim pause (a transformation, a world set piece, the time cap) freezes the fight: the match clock, the struggle's rings, the
	# finisher telegraph, the tutorial hint's clock, the parry and chain windows and the prompts' timers hold for it (sdt is 0), while
	# what is only drawn (cards, barks, banners, the crown's fades, the cinematic mode) keeps its real time.
	var sdt: float = dt
	if intro_active:
		# The intro is pre-clock: fight-time timers (the match clock, the prompts' three seconds, the legend's twelve) wait for the clock.
		sdt = 0.0
		intro_t += dt
		intro_left -= dt
		if intro_left <= 0.0:
			intro_active = false   # its clock_start never came: do not hide the HUD for good
			intro_kind = "full"
			intro_since = 0.0
			sdt = dt
	else:
		intro_since += dt
	if sim_paused:
		sdt = 0.0
		sim_pause_left -= dt
		if sim_pause_left <= 0.0:
			sim_paused = false   # its pause_end never came: do not freeze the HUD for good
			sim_pause_kind = ""
			sdt = dt
	t_now += sdt
	for k in swing_behind.keys():
		if t_now >= float(swing_behind[k]):
			swing_behind.erase(k)
	for bs in range(2):
		if bool(_behind_pending[bs]):
			var bm: UiFighterModel = model(bs)
			if bm != null and bm.teach == UiData.t("prompt.horde_behind_hint") and bm.teach_hold > 0.0:
				_behind_up[bs] = float(_behind_up[bs]) + sdt
				if float(_behind_up[bs]) >= BEHIND_COUNTS_AFTER:
					_behind_n[bs] = int(_behind_n[bs]) + 1
					_behind_pending[bs] = false
			else:
				_behind_pending[bs] = false   # it went before it had been up a second (a reset, a pause): not counted
	damage_age += dt
	_step_struggle(sdt)
	if not telegraph.is_empty():
		telegraph["age"] = float(telegraph["age"]) + sdt
		if float(telegraph["age"]) > 8.0 or (float(telegraph["end"]) >= 0.0 and float(telegraph["age"]) - float(telegraph["end"]) > 0.4):
			telegraph = {}
	if not hint.is_empty():
		hint["age"] = float(hint["age"]) + sdt
		if str(hint["kind"]) == "done" and not keep_hints and float(hint["age"]) > 2.6:
			hint = {}
		elif str(hint["id"]) == "launch" and float(hint["age"]) > 6.0:
			hint = {}   # the launch hint is shown once and goes by itself
	alert = _age_alert(alert, sdt)
	alert_other = _age_alert(alert_other, sdt)
	if alert.is_empty() and not alert_other.is_empty():
		alert = alert_other
		alert_other = {}
	if not tug.is_empty():
		tug["age"] = float(tug["age"]) + sdt
		tug["pulse_t"] = float(tug["pulse_t"]) + sdt
		var live: Array = []
		for mk in tug["marks"]:
			mk["age"] = float(mk["age"]) + sdt
			if float(mk["age"]) < TUG_MARK_LIFE:
				live.append(mk)
		tug["marks"] = live
		if str(tug["end"]) != "":
			tug["end_t"] = float(tug["end_t"]) + sdt
			if float(tug["end_t"]) > TUG_END_HOLD:
				tug = {}
		elif float(tug["age"]) > 12.0:
			tug = {}   # an end cue that never came: the struggle does not stay drawn
			_cap("", 0.0)
	sounds.advance(sdt)
	if not caption.is_empty() and float(caption["left"]) >= 0.0:
		caption["left"] = float(caption["left"]) - sdt
		if float(caption["left"]) <= 0.0:
			caption = {}
	for m in models:
		m.advance(dt, sdt)
		if _lost_trail_left.has(m.slot):
			_lost_trail_left[m.slot] -= sdt
			if _lost_trail_left[m.slot] <= 0.0:
				_lost_trail_left.erase(m.slot)
				m.lost_trail = false
	if models.size() == 2:
		for gm in models:
			var rv: UiFighterModel = models[1 - gm.slot] if (gm.slot == 0 or gm.slot == 1) else null
			gm.gauge_full = rv != null and rv.run_to > 0 and rv.run_n >= rv.run_to and rv.run_t < 2.5 and (not gm.launcher_known or gm.launcher_ready)
	cinematic_left = maxf(0.0, cinematic_left - dt)
	hazard_left = maxf(0.0, hazard_left - dt)
	if crown_locked():
		for lm in models:
			lm.crown_hold = 0.0
			lm.crown_a = move_toward(lm.crown_a, 0.0, dt / 0.1)
	if cinematic_left <= 0.0 and cinematic_kind != "":
		cinematic_kind = ""
		for m in models:
			m.cinematic = ""
	var new_mode: int = Mode.CINEMATIC if cinematic_left > 0.0 else (Mode.HAZARD if hazard_left > 0.0 else Mode.NORMAL)
	mode = new_mode
	if not banner.is_empty() and world_card == null:
		# A wave banner gives way to a player's body once, never twice. Before it has been shown for BANNER_READ_MIN it is held back (not drawn, clock waiting) from the first frame a body is in its place until the body has gone;
		# after that, a body in its place ends it at once (a clean cut, no fade). So it is always read for at least a second, never blinks, and is never dropped while held back: it shows as soon as the place is clear.
		var hs: int = int(banner.get("hs", 0))
		if bool(banner.get("cover", false)):
			if hs == 0 and banner_covered and float(banner["age"]) < BANNER_READ_MIN - 0.001:
				hs = 1
			elif hs == 1 and not banner_covered:
				hs = 2
			banner["hs"] = hs
			if hs != 1 and banner_covered and float(banner["age"]) >= BANNER_READ_MIN - 0.001:
				banner_cut = {"text": str(banner.get("text", ""))}
				banner = {}
		if not banner.is_empty() and hs != 1:
			banner["age"] = float(banner["age"]) + dt
			if float(banner["age"]) > float(banner["dur"]):
				banner = {}
	if banner.is_empty() and not banner_cut.is_empty() and not banner_covered:
		banner_cut = {}   # the body has been clear for the HUD's hold: the slot is free again
	if world_card != null:
		world_card.age += dt
		if world_card.age > world_card.life:
			world_card = null
	_age_cards(dt)
	_age_barks(dt)
	_schedule_cards(dt)
	stats["max_cards_visible"] = maxi(stats["max_cards_visible"], cards.size())
	stats["max_barks_visible"] = maxi(stats["max_barks_visible"], barks.size())


func _age_cards(dt: float) -> void:
	var keep: Array = []
	for c in cards:
		c.age += dt
		if c.age < c.life:
			keep.append(c)
	cards = keep
	var still: Array = []
	for c in waiting:
		c.wait += dt
		var limit: float = UiLook.CARD_WAIT_BREAK if c.priority == PRIO_BREAK else UiLook.CARD_WAIT_MAX
		if c.wait <= limit:
			still.append(c)
		else:
			stats["cards_dropped"] += 1
	waiting = still


func _age_barks(dt: float) -> void:
	var keep: Array = []
	for b in barks:
		b.age += dt
		_fire_cues(b)
		if b.age < b.reveal_time + b.dur:
			keep.append(b)
		else:
			_bark_end[b.slot] = t_now
	barks = keep
	# A queued line takes the place of a finished one for its speaker; a line that waited too long is dropped.
	var still: Array = []
	for w in bark_wait:
		w.wait += dt
		var taken := false
		for v in barks:
			if v.slot == w.slot:
				taken = true
		if not taken and barks.size() < UiLook.CAP_BARK_LINES[mode] and not (mode == Mode.CINEMATIC and w.priority < 3):
			w.chained = t_now - float(_bark_end.get(w.slot, -9.0)) < 0.2
			barks.append(w)
			stats["barks_shown"] += 1
			_decide_face(w)
		elif w.wait < 1.5:
			still.append(w)
	bark_wait = still
	_trim_barks()


func _fire_cues(b: Bark) -> void:
	while b.fired < b.cues.size():
		var c: Dictionary = b.cues[b.fired]
		var at_char: int = int(c.get("at", 0))
		if UiBarkTiming.time_for_char(b.text, at_char, _intensity_of(b)) > b.age:
			break
		b.fired += 1
		var m: UiFighterModel = model(b.slot)
		if m != null:
			m.cue = 0.0
			m.cue_intensity = clampi(int(c.get("intensity", 1)), 0, 3)


func _schedule_cards(dt: float) -> void:
	if UiFast.on and cards.is_empty() and waiting.is_empty():
		return   # nothing shown and nothing waiting: the loop below would build its lists and find them empty
	var cap: int = mini(UiLook.CAP_CARDS_PER_SIDE[mode], cap_limit)
	for slot in range(models.size()):
		var vis: Array = cards_of(slot)
		# The mode shrank the cap (a cinematic began): retire extras now, lowest priority and oldest first.
		var live: Array = vis.filter(func(c): return not c.fading)
		while live.size() > cap:
			var worst = live[0]
			for c in live:
				if c.priority > worst.priority or (c.priority == worst.priority and c.age > worst.age):
					worst = c
			worst.fading = true
			worst.life = minf(worst.life, worst.age + UiLook.CARD_FADE)
			live.erase(worst)
			stats["cards_evicted"] += 1
		# Admit waiting cards for this side: breaks first, then stages, then older first.
		var queue: Array = waiting.filter(func(c): return c.slot == slot)
		queue.sort_custom(func(a, b): return a.priority < b.priority or (a.priority == b.priority and a.wait > b.wait))
		for c in queue:
			if live.size() >= cap:
				# A waiting break may push out a lower-priority card that has already had a moment on screen.
				if c.priority == PRIO_BREAK:
					var victim = null
					for v in live:
						if (v.priority > PRIO_BREAK and v.age >= 0.35) or (v.priority == PRIO_BREAK and v.age >= 0.8):
							if victim == null or v.priority > victim.priority or (v.priority == victim.priority and v.age > victim.age):
								victim = v
					if victim != null:
						victim.fading = true
						victim.life = minf(victim.life, victim.age + UiLook.CARD_FADE)
						live.erase(victim)
						stats["cards_evicted"] += 1
					else:
						continue
				else:
					continue
			waiting.erase(c)
			c.shown = true
			c.age = 0.0
			cards.append(c)
			live.append(c)
			stats["cards_shown"] += 1
