class_name AudioCues
extends RefCounted
## Turns the sim's fx events into sound cues: which sound, which variant, how loud, how high, where. A cue is a request,
## not playback, so this runs headless and is tested without a sound card. The host feeds it the events it just drained
## from S.out.fx (before clearing them), and hands the cues it returns to AudioVoices.
##
## Rules, from docs/architecture/overview.md section 3 and docs/audio/direction.md:
##   * It reads the sim and never writes it.
##   * Its only randomness is its own stream, seeded from the match seed under the reserved id "audio", so a replay
##     picks the same variants and the sim's RNG is never touched.
##   * Sound follows the sim and never changes its timing; a cue is made in the tick the event happens.
##   * Every threshold and scale is in data/cues.json.

const CUES_PATH := "res://audio/data/cues.json"
## A looped voice that follows the fight is silenced when nothing feeds it for LOOP_TTL_MS (a pause, a held card, a rematch), so
## its mapper sends a feed at least every LOOP_KEEP_TICKS while it should be heard. Safety numbers, not mix ones.
const LOOP_TTL_MS := 600
const LOOP_KEEP_TICKS := 15


class Cue:
	var sound: String = ""       # a bank id: "impact.light", "voice.protagonist.effort.heavy"
	var kind: String = "sfx"     # "sfx" or "voice"
	var variant: int = 0
	var x: float = 0.0           # world x, wrapped; the player turns it into a shortest-arc offset from the camera
	var y: float = 0.0           # world y, up, sea level 0
	var gain_db: float = 0.0
	var pitch: float = 1.0
	var priority: int = 0
	var bus: String = "Sfx"
	var group: String = ""       # a voice group replaces its own earlier voice ("voice.0" is fighter 0's mouth)
	var muffled: bool = false    # underwater: the player routes it through the low-pass bus
	var caption: String = ""     # for muted or deaf players; UI's captions read it
	var cls: String = ""         # a voice class that has a cap ("hit.light"): at most `cap` of them sound at once
	var cap: int = 0
	var duck: Array = []         # [{bus, db, ms}]: drop these buses for a moment while this cue sounds (the launcher's ping)
	var stop_group: String = ""  # a stop request, not a sound: fade out the voice in this group
	var fade_ms: int = 40
	var loop: bool = false       # a looped voice (the beam struggle's bed): it keeps sounding until a stop request
	var ttl_ms: int = 0          # a looped voice that must keep being fed: with no update for this long it is silenced until fed again (0: never)
	var feed: bool = false        # an update that only says the loop in `group` should still be heard: nothing about it changes
	var music: Dictionary = {}     # a word to the music player (AudioScore), not a sound: screen, sting, intensity, duck_db and duck_ms
	var update: bool = false     # not a new sound: move the looped voice in `group` to this gain, pitch and place over ramp_ms
	var ramp_ms: int = 100
	var ambient: bool = false    # an ambience bed (AudioWorld): at the listener, no distance and no pan
	var far: Dictionary = {}      # heard from far off, never cut by distance: {near, full, db (at full), pan (the most, of half a screen), skip_on_screen}


var cfg: Dictionary = {}
var bank: AudioBank
var _rng: SimRng
var _last_variant: Dictionary = {}    # sound id -> the variant played last
var _last_grunt: Dictionary = {}      # "fighter.gesture" -> sim time it last fired
var brawl: AudioBrawl                 # the brawl's cues (audio_brawl.gd)
var carry: AudioCarry                   # what the HUD no longer draws (audio_carry.gd), parked behind data/carry_cues.json `enabled`
var world: AudioWorld                   # biome sound: the beds and the surfaces (audio_world.gd), parked behind data/world_cues.json `enabled`
var tug: AudioTug                     # the beam struggle's (audio_tug.gd), parked behind data/tug_cues.json `enabled`
var coop: AudioCoop                   # the brink's call, the clash push, the pad's refusal knock, the charge stages (audio_coop.gd), parked behind data/coop_cues.json `enabled`
var moments: AudioMoments             # a beam's charge and fire, the KO, the big blows, a launch, the meteor's landing (audio_moments.gd), parked behind data/moment_cues.json `enabled`
var scene: AudioScene                 # the wind bed and the buildings (audio_scene.gd), switches in data/scene_cues.json
var score: AudioScore                 # what the music should be doing (audio_score.gd), nothing while data/music.json is off
var tear: AudioTear                   # the long tear of a skid (audio_tear.gd), off in data/tear_cues.json
var horde: AudioHorde                 # the horde's sounds (audio_horde.gd): its cues only come in a horde match
var beamtrial: AudioBeamTrial         # the beam trial's drain, pressure, count-in and surges (audio_beam_trial.gd), on only while the trial is
var snap: AudioSnap                   # the gravity well's snap: the dart, the miss, the held charge (audio_snap.gd); silent with the well off


func _init(p_bank: AudioBank = null) -> void:
	cfg = AudioBank.load_json(CUES_PATH)
	bank = p_bank if p_bank != null else AudioBank.new()
	brawl = AudioBrawl.new(self)
	tug = AudioTug.new(self)
	carry = AudioCarry.new(self)
	world = AudioWorld.new(self)
	moments = AudioMoments.new(self)
	coop = AudioCoop.new(self)
	scene = AudioScene.new(self)
	beamtrial = AudioBeamTrial.new(self)
	snap = AudioSnap.new(self)
	score = AudioScore.new(self)
	tear = AudioTear.new(self)
	horde = AudioHorde.new(self)
	reset(1)


## A new match: reseed the audio stream from the match seed and forget the history.
var last_tell: int = -999999         # the last tick a tell (a sound of rank `inset.tell_rank` or more) was made: the partner inset's cue never plays over one


func reset(p_seed: int) -> void:
	last_tell = -999999
	_rng = SimRng.new(SimRng.deriveSeed(p_seed, "audio"))
	_last_variant.clear()
	_last_grunt.clear()
	brawl.reset()
	tug.reset()
	carry.reset()
	world.reset()
	moments.reset()
	coop.reset()
	scene.reset()
	beamtrial.reset()
	snap.reset()
	score.reset()
	tear.reset()
	horde.reset()


## One tick's events, in order. Returns the cues to play.
func consume(S: SimState, events: Array) -> Array:
	var out: Array = []
	out.append_array(brawl.begin(S, events))
	beamtrial.begin(events)
	horde.begin(events)
	tear.begin(events)
	scene.begin(events)
	for e in events:
		match e.type:
			"damage":
				_damage(S, e, out)
			"cue":
				brawl.on_cue(S, e, out)
				beamtrial.on_cue(S, e, out)
				horde.on_cue(S, e, out)
				tug.on_cue(S, e, out)
				carry.on_cue(S, e, out)
				coop.on_cue(S, e, out)
				snap.on_cue(S, e, out)
			"crater":
				_crater(S, e, out)
			"flash":
				# a cosmetic event from the flash prototype: {actor, id}; ignored until the event carries both
				if e.get("actor") != null and e.get("id") != null:
					var c: Cue = flash(S, int(e.get("actor")), String(e.get("id")))
					if c != null:
						out.append(c)
	for e in events:
		if e.type in ["rush", "transform_ready", "form_hold", "form_release", "air_brake", "arena_turn"]:
			carry.on_event(S, e, out)
	if moments.enabled():
		for e in events:
			moments.on_event(S, e, out)
		moments.after(S, out)
	tug.after(S, out)
	beamtrial.after(S, out)
	snap.after(S, out)
	carry.after(S, out)
	tear.consume(S, events, out)      # before the world's slide sound, which stands down where a tear is being heard
	world.consume(S, events, out)
	scene.consume(S, events, out)
	score.consume(S, events, out)
	horde.note_tells(S, out)
	return out


## The partner inset (Camera's strip, docs/camera/partner-inset-plan.md; behind its switch `partnerInset`): the host calls this once, on the tick
## the strip opens a stakes or awesome inset, never for a hold or an Up hold. The cue sounds from that tick's consume (it needs the tick's own tells), so the host plays consume's output as always. Kind "stakes" or "awesome"; `partner_slot`
## is the partner's fighter. It is render-side, so it is not an event of the sim: with the switch off nothing calls it.
func partner_inset(S: SimState, kind: String, partner_slot: int) -> Array:
	return horde.partner_inset(S, kind, partner_slot)


## A big slab or plate lands, as the picture shows it (VFX's rubble_land; presentation only). The sound comes with the next consume.
func rubble_land(size: int, material: String, weight: float, x: float, y: float) -> void:
	scene.rubble_land(size, material, weight, x, y)


## The other fights' events (2v2): lists[j] is the j-th fight that is not the one in S, in fight order (SimHost.other_events()). Only the
## brink's call is read there today. Returns the cues; nothing when the set is off or the match has one fight.
func consume_others(S: SimState, lists: Array) -> Array:
	var out: Array = []
	if coop.enabled() and S.stage != null:
		coop.consume_others(S, lists, out)
	return out


## The cue for a head flash starting on a fighter (docs/art/flash-prototype-spec.md), in that fighter's sound family.
## Null if the fighter, the flash or the family is unknown. Rendering may call this directly when its flash starts.
func flash(S: SimState, actor: int, flash_id: String) -> Cue:
	if actor < 0 or actor >= S.fighters.size():
		return null
	var f = S.fighters[actor]
	var fam: String = bank.family_of_voice(String(cfg.fighters.get(f.id, "")))
	var id: String = "flash.%s.%s" % [flash_id, fam]
	var meta: Dictionary = cfg.flash
	if fam == "" or not bank.has_sound(id) or not meta.rank.has(flash_id):
		return null
	var cue := Cue.new()
	cue.sound = id
	cue.variant = 0
	cue.x = f.x
	cue.y = f.y + 30.0
	cue.gain_db = float(meta.gain_db)
	_vary(cue)
	cue.priority = int(meta.priority_base) - int(meta.priority_step) * int(meta.rank[flash_id])
	cue.bus = String(meta.bus)
	cue.group = "flash.%d" % actor
	cue.caption = ""
	return cue


func _damage(S: SimState, e, out: Array) -> void:
	if beamtrial.covers(e):
		return      # a tick inside a beam (the trial): the drain's layer carries it, never a hit sound a tick
	var d: Dictionary = cfg.damage
	if horde.swept_damage(S, e):      # a Pile-On beam's body: one rush for the beam (horde.sweep), not a hit a body
		for rule in cfg.get("grunts", []):
			if rule.on == "damage" and e.amount >= float(rule.get("min_amount", 0.0)):
				_grunt(S, rule, e, out)
		return
	if brawl.handles(e) or brawl.covers(S, e):
		if brawl.handles(e):
			out.append_array(brawl.hit(S, e))
		for rule in cfg.get("grunts", []):
			if rule.on == "damage" and e.amount >= float(rule.get("min_amount", 0.0)):
				_grunt(S, rule, e, out)
		return
	if scene.covers(e):      # a sent body's hit on another body: its own thud (scene body_hit), not a fist's
		for rule in cfg.get("grunts", []):
			if rule.on == "damage" and e.amount >= float(rule.get("min_amount", 0.0)):
				_grunt(S, rule, e, out)
		return
	var id: String = ""
	for c in d.classes:
		if e.amount < float(c.below):
			id = c.sound
			break
	if id == "":
		return
	if not tear.wear(S, e):      # a torn slide's own friction wear is no blow
		out.append(make_sfx(S, id, e.x, e.y, e.amount, d))
	for rule in cfg.get("grunts", []):
		if rule.on == "damage" and e.amount >= float(rule.get("min_amount", 0.0)):
			_grunt(S, rule, e, out)


func _crater(S: SimState, e, out: Array) -> void:
	var c: Dictionary = cfg.crater
	if e.energy < float(c.min_energy):
		return
	var cue: Cue = make_sfx(S, c.sound, e.x, e.y, e.energy, c)
	var late: Dictionary = horde.slam_crater(S, float(e.x))   # a Pile-On slam's own crater: after the body's hit, and under it
	if late.is_empty():
		out.append(cue)
		return
	cue.gain_db += float(late.gain_db)
	brawl.later(cue, int(late.ticks))


## A finished cue for a sound, with the muffle test and the usual small random spread in pitch and level. The brawl's
## cues are built here so that one stream does all the picking.
func make_cue(sound: String, x: float, y: float, gain_db: float, pitch: float, priority: int, bus: String, cls: String, cap: int, caption: String, S: SimState) -> Cue:
	var cue := Cue.new()
	cue.sound = sound
	cue.variant = _pick_variant(sound)
	cue.x = x
	cue.y = y
	cue.gain_db = gain_db
	cue.pitch = pitch
	_vary(cue)
	cue.priority = priority
	cue.bus = bus
	cue.cls = cls
	cue.cap = cap
	cue.caption = caption
	cue.muffled = _muffled(S, x, y)
	return cue


## A bank sound scaled by size: bigger means lower and louder (so a huge crater is a deep, long crash). S may be null
## (tools and the demo) when the sound is above sea level.
func make_sfx(S: SimState, id: String, x: float, y: float, size: float, scale: Dictionary) -> Cue:
	var s: float = maxf(size, 0.001) / float(scale.ref)
	var cue := Cue.new()
	var meta: Dictionary = cfg.sounds[id]
	cue.sound = id
	cue.variant = _pick_variant(id)
	cue.x = x
	cue.y = y
	cue.pitch = clampf(pow(s, float(scale.pitch_exp)), float(scale.pitch_min), float(scale.pitch_max))
	cue.gain_db = clampf(20.0 * float(scale.gain_exp) * log(s) / log(10.0), float(scale.gain_db_min), float(scale.gain_db_max))
	_vary(cue)
	cue.priority = int(meta.priority)
	cue.bus = String(meta.bus)
	cue.caption = String(meta.get("caption", ""))
	cue.muffled = _muffled(S, x, y)
	return cue


## A fighter's grunt for a rule, if the fighter has that gesture, is off cooldown and the dice allow it.
func _grunt(S: SimState, rule: Dictionary, e, out: Array) -> void:
	var hurt: int = int(e.victim) if String(e.type) == "damage" else -1
	if hurt >= 0 and hurt < S.fighters.size() and S.fighters[hurt].out:
		return      # the hurt body has left the field (a pack body counted down as it lands): the nearest fighter to the spot is somebody else
	var idx: int = _victim(S, e.x, e.y)
	if idx < 0:
		return
	if rule.who == "attacker":
		idx = 1 - idx if S.fighters.size() == 2 else -1
	if idx < 0:
		return
	var f = S.fighters[idx]
	var voice: String = String(cfg.fighters.get(f.id, ""))
	# One shared cooldown per fighter and rule, so the pool does not stack grunts.
	var key: String = "%d.%s" % [idx, String(rule.get("gesture", "pool"))]
	if voice == "" or S.T - float(_last_grunt.get(key, -99.0)) < float(rule.cooldown_s):
		return
	if _rng.next() >= float(rule.chance):
		return
	var gesture: String = String(rule.gesture) if rule.has("gesture") else _from_pool(rule.pool)
	var id: String = "voice.%s.%s" % [voice, gesture]
	if not bank.has_sound(id):
		return
	_last_grunt[key] = S.T
	var cue := Cue.new()
	cue.sound = id
	cue.kind = "voice"
	cue.variant = _pick_variant(id)
	cue.x = f.x
	cue.y = f.y
	cue.gain_db = float(rule.gain_db)
	if rule.has("pitch_per_ln"):
		# the bigger the hit, the higher the cry
		cue.pitch = clampf(1.0 + float(rule.pitch_per_ln) * log(maxf(e.amount, 1.0) / float(rule.ref)), 0.85, 1.25)
	_vary(cue)
	cue.priority = int(rule.priority)
	cue.bus = "Voice"
	cue.group = "voice.%d" % idx
	cue.caption = String(_grunt_caption(voice, gesture))
	cue.muffled = _muffled(S, f.x, f.y)
	out.append(cue)


## The fighter nearest to a point along the shortest arc: in a 1v1 the one who was hit.
func _victim(S: SimState, x: float, y: float) -> int:
	var best: int = -1
	var bd: float = INF
	for i in range(S.fighters.size()):
		var f = S.fighters[i]
		var d: float = absf(SimWrap.sdx(f.x, x)) + 0.25 * absf(f.y - y)
		if d < bd:
			bd = d
			best = i
	return best


## A weighted draw from {gesture: weight} with the audio stream.
func _from_pool(pool: Dictionary) -> String:
	var total: float = 0.0
	for k in pool:
		total += float(pool[k])
	var r: float = _rng.next() * total
	for k in pool:
		r -= float(pool[k])
		if r <= 0.0:
			return String(k)
	return String(pool.keys()[0])


func _grunt_caption(voice: String, gesture: String) -> String:
	return bank.grunts.get("voices", {}).get(voice, {}).get("gestures", {}).get(gesture, {}).get("caption", "")


func _pick_variant(id: String) -> int:
	var n: int = bank.variants(id)
	var v: int = int(_rng.next() * n) % n
	if n > 1 and v == int(_last_variant.get(id, -1)):
		v = (v + 1) % n
	_last_variant[id] = v
	return v


## Small random spread in pitch and level, so the same sound never plays twice identically.
func _vary(cue: Cue) -> void:
	var v: Dictionary = cfg.variation
	cue.pitch *= 1.0 + float(v.pitch) * (_rng.next() * 2.0 - 1.0)
	cue.gain_db += float(v.gain_db) * (_rng.next() * 2.0 - 1.0)


func _muffled(S: SimState, x: float, y: float) -> bool:
	var m: Dictionary = cfg.muffle
	if y >= float(m.below_y):
		return false
	return not bool(m.over_sea_only) or WorldTerrain.seaAt(S, x)
