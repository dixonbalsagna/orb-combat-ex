class_name AudioBank
extends RefCounted
## The sound bank: renders each sound from its recipe (data/impacts.json, data/grunts.json) the first time it is asked
## for and keeps the AudioStreamWAV. A sound is a pure function of its recipe and the fixed bank seed, so the bank is
## identical on every machine and in every match; which variant plays in a match is the cue mapper's business.
##
## Ids: "impact.light" and the other impact recipes; "voice.<voice>.<gesture>", for example
## "voice.protagonist.effort.heavy".

const IMPACTS_PATH := "res://audio/data/impacts.json"
const GRUNTS_PATH := "res://audio/data/grunts.json"
const FLASH_PATH := "res://audio/data/flash_cues.json"
const BABBLE_PATH := "res://audio/data/babble.json"
const TUG_PATH := "res://audio/data/tug_cues.json"
const CUES_PATH := "res://audio/data/cues.json"
const CARRY_PATH := "res://audio/data/carry_cues.json"
const WORLD_PATH := "res://audio/data/world_cues.json"
const SCENE_PATH := "res://audio/data/scene_cues.json"
const BEAM_PATH := "res://audio/data/beam_trial_cues.json"
const CHUNK_PATH := "res://audio/data/chunk_cues.json"
const SNAP_PATH := "res://audio/data/snap_cues.json"
const HORDE_PATH := "res://audio/data/horde_cues.json"
const HORDE_DATA_PATH := "res://data/fight/horde.json"      # the horde's data: its four new sounds are warmed only in a build that has it
const WELL_PATH := "res://data/fight/well.json"      # the gravity well's data: the snap's sounds are warmed only in a build that has it

var impacts: Dictionary = {}
var grunts: Dictionary = {}
var babble: Dictionary = {}       # babble.json: the babble voice (syllable bank, moods, timeline)
var drones: Dictionary = {}       # tug_cues.json `drones`: seamless loops (ids drone.<name>); not part of ids()
var _tug_on: bool = false       # tug_cues.json `enabled`: the drones are warmed only when the struggle is switched on
var world: Dictionary = {}         # world_cues.json: the ambience beds (ids amb.<name>) and the surface sounds (ids surf.<surface>.hit and .slide)
var flashes: Dictionary = {}      # flash_cues.json: the 12 head-flash cues and the four sound families
var scene: Dictionary = {}        # scene_cues.json: the building and menu sounds (impact recipes) and the wind bed (amb.wind)
var chunk: Dictionary = {}        # chunk_cues.json: the brawl pass's hits (replacing impacts.json ids while on) and its launch
var chunk_force: int = -1         # a tool's switch for them: -1 as the data says, 0 off, 1 on (set before anything is rendered)
var beam: Dictionary = {}         # beam_trial_cues.json: the beam trial's sounds and its two loops (amb.drain, amb.press)
var tear: Dictionary = {}         # tear_cues.json: the long tear of a skid (ids tear.piece.*, tear.heap.*, tear.after.*, and the loops tear.bed.*)
var snap: Dictionary = {}         # snap_cues.json: the snap's two sounds and its held-charge loop (amb.snaphold)
var horde: Dictionary = {}        # horde_cues.json: the horde's four new sounds (horde.wave, .heart, .down, .up)
var _cache: Dictionary = {}       # "id#variant" -> AudioStreamWAV
var render_ms: Dictionary = {}    # "id#variant" -> milliseconds it took to render
var _queue: Array = []            # [id, variant] pairs still to render for warm_step()
var warming: bool = false         # the async warm-up is running: sounds are being rendered a few at a time across frames (docs/audio/warm-async.md)
var async_ok: bool = false        # a node in the tree gives the warm-up its frames (AudioVoices sets it when it enters the tree)
var skipped: int = 0              # plays dropped (silent) because the sound was not rendered yet while warming
var _wq: Array = []               # [id, variant] pairs still to render for the async warm-up, in the order they are wanted
## The common hits, named by Performance's phone probe as the cues lost most (impact.light, impact.light.lite, impact.heavy, energy.bolt, then
## crater, whiff, medium): FIRST are the cheap ones (about 85 ms of CPU in all at 1x), rendered in the run's first slice and before anything
## else; SECOND are the dear ones (heavy, crater, medium, the blast), right after the intro's babble and grunts. Within a rank: this order.
const WARM_FIRST := ["impact.light", "impact.light.lite", "impact.whiff", "impact.guard", "impact.absorbed", "energy.bolt", "energy.bolt.lite", "windup.medium", "ui.launcher",
	"launcher.rest", "perfect.tick", "perfect.tok", "perfect.break", "charge.tick.light", "charge.tick.heavy", "energy.gather", "double.charge", "ui.move", "ui.confirm", "ui.back"]
const WARM_SECOND := ["impact.medium", "impact.heavy", "impact.crater", "energy.blast", "windup.heavy", "impact.double", "impact.medium.grind", "charge.hum", "charge.hum.y"]
signal warmed                     # the async warm-up has rendered everything it was given
var boot_slice_us: int = 120000   # the run's first slice, inside warm() at boot: long enough for the FIRST set at 1x (a block of 0.1 s in a boot of 25 s or more)
var _boot_slice: bool = false
var warm_quiet: int = -1          # the host's word: 1 nothing is playing (a card, a menu, the sim paused), 0 a fight is on, -1 judge by the cue traffic
var quiet_budget_us: int = 25000  # microseconds of synthesis a frame while nothing is playing (a long frame costs nothing behind a card)
var play_budget_us: int = 6000    # ... while a fight is on
var pending_budget_us: int = 10000   # ... while cues wait for their sound in play
var last_ask_ms: int = -100000    # when AudioVoices was last asked for any cue (the traffic)
var quiet_after_ms: int = 1500    # no cue asked for this long is "nothing is playing" when the host has not said
var deferred_n: int = 0           # cues waiting in AudioVoices for their sound to be rendered
var deferred_played: int = 0      # cues that waited and then played
var skipped_log: Array = []       # debug ring of the last 64 cues lost: {sound, variant, why, late_ms, ms}
var skipped_by_sound: Dictionary = {}


func _init() -> void:
	impacts = load_json(IMPACTS_PATH)
	grunts = load_json(GRUNTS_PATH)
	flashes = load_json(FLASH_PATH)
	babble = load_json(BABBLE_PATH)
	var tug: Dictionary = load_json(TUG_PATH)
	drones = tug.get("drones", {})
	_tug_on = bool(tug.get("enabled", false))
	drones.merge(load_json(CARRY_PATH).get("drones", {}))
	world = load_json(WORLD_PATH)
	scene = load_json(SCENE_PATH)
	beam = load_json(BEAM_PATH)
	chunk = load_json(CHUNK_PATH)
	snap = load_json(SNAP_PATH)
	tear = load_json(AudioTear.PATH)
	horde = load_json(HORDE_PATH)


static func load_json(path: String) -> Dictionary:
	var text: String = FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("AudioBank: cannot read %s" % path)
		return {}
	return parsed


## The sound family (circles, blades, wedges, steps) of a fighter's voice id, or "".
func family_of_voice(voice: String) -> String:
	for k in flashes.get("families", {}):
		if flashes.families[k].voice == voice:
			return k
	return ""


## The babble bank ids for the given voices (all voices if empty): every syllable in the voice's lexicon in every
## timbre, and the laugh. About 60 short clips per voice.
func babble_ids(voices: Array = []) -> Array:
	var out: Array = []
	for v in babble.get("voices", {}):
		if not voices.is_empty() and not (v in voices):
			continue
		for tm in babble.timbres:
			for syl in babble.voices[v].lexicon:
				out.append("babble.%s.%s.%s" % [v, tm, syl])
		out.append("babble.%s.laugh" % v)
		if babble.voices[v].has("laugh_boom"):
			out.append("babble.%s.laugh_boom" % v)
		if babble.voices[v].has("blip"):
			out.append("babble.%s.blip" % v)
	return out


## "flash.<flash>.<family>" for every flash and family (or just the families of the given voices). Not part of ids()
## or warm(): the surge is 4.4 s long, so render these only for the fighters in the match.
func flash_ids(voices: Array = []) -> Array:
	var out: Array = []
	for fam in flashes.get("families", {}):
		if not voices.is_empty() and not (flashes.families[fam].voice in voices):
			continue
		for fl in flashes.get("flashes", {}):
			if not bool(flashes.flashes[fl].get("held", false)):
				out.append("flash.%s.%s" % [fl, fam])
	return out


## The brawl pass is on (data/chunk_cues.json).
func chunk_on() -> bool:
	return bool(chunk.get("enabled", false)) if chunk_force < 0 else chunk_force == 1


## The recipe one variant is made from: a sound with `takes` uses take (variant modulo their number) over its own keys.
static func take_of(r: Dictionary, v: int) -> Dictionary:
	if not r.has("takes"):
		return r
	var out: Dictionary = r.duplicate()
	var takes: Array = r.takes
	out.merge(takes[v % takes.size()], true)
	out.erase("takes")
	return out


## Every sound id the bank can render.
func ids() -> Array:
	var out: Array = []
	for k in impacts.get("sounds", {}):
		out.append(k)
	for k in scene.get("sounds", {}):
		out.append(k)
	if chunk_on():
		for k in chunk.get("sounds", {}):
			if not out.has(k):
				out.append(k)
	for v in grunts.get("voices", {}):
		for g in grunts.voices[v].gestures:
			out.append("voice.%s.%s" % [v, g])
	return out


func has_sound(id: String) -> bool:
	return _recipe(id).size() > 0


func variants(id: String) -> int:
	return maxi(1, int(_recipe(id).get("variants", 1)))


## The mono samples of one variant (rendered fresh each call; stream() caches the wrapped stream).
func buffer(id: String, variant: int) -> PackedFloat32Array:
	var r: Dictionary = _recipe(id)
	if r.is_empty():
		return PackedFloat32Array()
	var v: int = posmod(variant, variants(id))
	if id.begins_with("amb."):
		return AmbienceSynth.render(r)
	if id.begins_with("drone."):
		return DroneSynth.render(r)
	if id.begins_with("tear.bed."):
		return TearSynth.render(r, int(impacts.get("bank_seed", 0)), id)
	if id.begins_with("babble."):
		var bp: PackedStringArray = id.split(".")
		if bp.size() == 3:
			if bp[2] == "blip":
				return BabbleSynth.blip(babble, bp[1])
			return BabbleSynth.laugh(babble, bp[1], v, bp[2] == "laugh_boom")
		return BabbleSynth.render(id, babble)
	if id.begins_with("flash."):
		var p: PackedStringArray = id.split(".")
		return FlashSynth.render(r, flashes.families[p[2]], p[2], int(flashes.rate), int(flashes.bank_seed), p[1])
	if id.begins_with("voice."):
		return GruntSynth.render(r, int(grunts.get("bank_seed", 0)), id, v)
	return ImpactSynth.render(take_of(r, v), int(impacts.get("bank_seed", 0)), id, v)


func rate_of(id: String) -> int:
	if id.begins_with("amb."):
		return int(_recipe(id).get("rate", 16000))
	if id.begins_with("drone."):
		return int(_recipe(id).get("rate", 32000))
	if id.begins_with("babble."):
		return int(babble.get("rate", 12000))
	if id.begins_with("flash."):
		return int(flashes.get("rate", 16000))
	return int(_recipe(id).get("rate", 32000))


## How long a variant plays at normal pitch, in seconds (UI times a line's text to its grunt with this).
func duration(id: String, variant: int) -> float:
	return stream(id, variant).get_length()


func stream(id: String, variant: int) -> AudioStreamWAV:
	var v: int = posmod(variant, variants(id))
	var key: String = "%s#%d" % [id, v]
	if _cache.has(key):
		return _cache[key]
	var t0: int = Time.get_ticks_usec()
	var w: AudioStreamWAV = AudioDsp.to_wav(buffer(id, v), rate_of(id))
	render_ms[key] = (Time.get_ticks_usec() - t0) / 1000.0
	_cache[key] = w
	return w


## The voices of the roster (cues.json `fighters`): the head-flash families and the babble are warmed for these.
func roster_voices() -> Array:
	var out: Array = []
	var f: Dictionary = load_json(CUES_PATH).get("fighters", {})
	for k in f:
		if not (String(f[k]) in out):
			out.append(String(f[k]))
	return out


## The sounds a match can play that are not in ids(): the head flashes of the roster's voices (one family each), every
## voice's babble, and the beam struggle's drones when it is switched on. First play of any of these used to render it
## in the middle of a fight (7 to 23 ms).
func extra_ids() -> Array:
	var out: Array = []
	out.append_array(flash_ids(roster_voices()))
	out.append_array(babble_ids())
	if _tug_on:
		for k in drones:
			out.append("drone." + String(k))
	if bool(world.get("enabled", false)):
		for k in world.get("sounds", {}):
			out.append(String(k))      # the surfaces; the beds are warmed by the host for the ring (AudioWorld.warm_beds)
	elif bool(scene.get("wind", {}).get("enabled", false)):
		out.append(String(scene.wind.sound))      # the one wind bed (AudioScene); it stands down when the biome beds are on
	if bool(beam.get("enabled", false)) and AudioBeamTrial.sim_on():      # only with the beam trial on: off, nothing of it is rendered
		for k in beam.get("sounds", {}):
			out.append(String(k))
		for k in beam.get("beds", {}):
			out.append("amb." + String(k))
	if bool(snap.get("enabled", false)) and FileAccess.file_exists(WELL_PATH):      # only in a build with the gravity well
		for k in snap.get("sounds", {}):
			out.append(String(k))
		for k in snap.get("beds", {}):
			out.append("amb." + String(k))
	if bool(horde.get("enabled", false)) and FileAccess.file_exists(HORDE_DATA_PATH):      # only in a build with the horde
		for k in horde.get("sounds", {}):
			if String(k).begins_with("horde.roof.") and not WorldBrunt.roofOn():      # only with World's roof send on
				continue
			if String(k) == "horde.half" and not bool(load_json(HORDE_DATA_PATH).get("blow", {}).get("flurry", {}).get("enabled", false)):      # only with the flurry on (horde.json blow.flurry)
				continue
			out.append(String(k))
	if (bool(tear.get("enabled", false)) and FileAccess.file_exists(AudioTear.STEPS)) or bool(tear.get("feet", {}).get("enabled", false)):      # the tear (needs VFX's step list) or a slide on the feet
		for k in tear.get("sounds", {}):
			out.append(String(k))
	return out


## Render every variant now, so nothing is rendered in the middle of a fight. Returns the milliseconds taken.
func warm(with_extras: bool = true) -> float:
	if async_ok and DisplayServer.get_name() != "headless":
		warm_async_begin(with_extras)      # a game with a node in the tree and a screen: the same work across frames, not one block
		return 0.0
	var t0: int = Time.get_ticks_usec()
	for id in ids():
		for v in range(variants(id)):
			stream(id, v)
	if with_extras:
		for id in extra_ids():
			for v in range(variants(id)):
				stream(id, v)
	return (Time.get_ticks_usec() - t0) / 1000.0


## The same work in slices, for a loading screen or the first frames of a match: call warm_begin() once, then
## warm_step() each frame until it returns false. One call renders one variant (2 to 60 ms on a desktop).
func warm_begin(only_voices: Array = [], with_flash: bool = false, with_babble: bool = false) -> void:
	_queue.clear()
	if with_babble:
		for id in babble_ids(only_voices):
			for v in range(variants(id)):
				_queue.append([id, v])
	if with_flash:
		for id in flash_ids(only_voices):
			_queue.append([id, 0])
	for id in ids():
		if id.begins_with("voice.") and not only_voices.is_empty() and not (id.split(".")[1] in only_voices):
			continue
		for v in range(variants(id)):
			_queue.append([id, v])


## Render the next queued variant. Returns true while more remain.
func warm_step() -> bool:
	if _queue.is_empty():
		return false
	var q: Array = _queue.pop_front()
	stream(q[0], q[1])
	return not _queue.is_empty()


## ---- the warm-up across frames (docs/audio/warm-async.md). The same sounds, rendered by the same code in the same order of arithmetic
## (the coroutine twins in the synths), a few milliseconds a frame (AudioSlice.budget_us), most wanted first. A sound asked for before
## it is rendered is dropped (AudioVoices) while the warm-up runs; once it is over, an un-warmed sound renders on its first play as ever.

## The coroutine twin of buffer(): the same dispatch, the long loops yield to AudioSlice.
func buffer_a(id: String, variant: int) -> PackedFloat32Array:
	var r: Dictionary = _recipe(id)
	if r.is_empty():
		return PackedFloat32Array()
	var v: int = posmod(variant, variants(id))
	if id.begins_with("amb."):
		return await AmbienceSynth.render_a(r)
	if id.begins_with("drone."):
		return await DroneSynth.render_a(r)
	if id.begins_with("tear.bed."):
		return await TearSynth.render_a(r, int(impacts.get("bank_seed", 0)), id)
	if id.begins_with("babble."):
		var bp: PackedStringArray = id.split(".")
		if bp.size() == 3:
			if bp[2] == "blip":
				return await BabbleSynth.blip_a(babble, bp[1])
			return await BabbleSynth.laugh_a(babble, bp[1], v, bp[2] == "laugh_boom")
		return await BabbleSynth.render_a(id, babble)
	if id.begins_with("flash."):
		var p: PackedStringArray = id.split(".")
		return await FlashSynth.render_a(r, flashes.families[p[2]], p[2], int(flashes.rate), int(flashes.bank_seed), p[1])
	if id.begins_with("voice."):
		return await GruntSynth.render_a(r, int(grunts.get("bank_seed", 0)), id, v)
	return await ImpactSynth.render_a(take_of(r, v), int(impacts.get("bank_seed", 0)), id, v)


## The coroutine twin of stream(): the same stream, cached the same way.
func stream_a(id: String, variant: int) -> AudioStreamWAV:
	var v: int = posmod(variant, variants(id))
	var key: String = "%s#%d" % [id, v]
	if _cache.has(key):
		return _cache[key]
	var buf: PackedFloat32Array = await buffer_a(id, v)
	var w: AudioStreamWAV = await AudioDspA.to_wav(buf, rate_of(id))
	if not _cache.has(key):          # a sync play may have rendered it meanwhile: keep that one
		_cache[key] = w
	return _cache[key]


## The variant of this sound to play now: the one asked for if it is rendered, else any that is (the variants differ by a little pitch, decay
## and level only), else -1.
func pick_ready(id: String, variant: int) -> int:
	var n: int = variants(id)
	var v: int = posmod(variant, n)
	if _cache.has("%s#%d" % [id, v]):
		return v
	for k in range(n):
		if _cache.has("%s#%d" % [id, k]):
			return k
	return -1


## Is this variant rendered (so a play is free)?
func is_ready(id: String, variant: int) -> bool:
	return _cache.has("%s#%d" % [id, posmod(variant, variants(id))])


## Most wanted first: the babble and the grunts of the intro, then the hits and the rest of the match's sounds, then the head flashes,
## then the optional sets (drones, surfaces). Within a rank, the bank's own order.
func warm_rank(id: String) -> int:
	if WARM_FIRST.has(id):
		return 0
	if id.begins_with("babble."):
		return 1
	if id.begins_with("voice."):
		return 2
	if WARM_SECOND.has(id):
		return 3
	if id.begins_with("flash."):
		return 5
	if id.begins_with("drone.") or id.begins_with("amb.") or id.begins_with("surf."):
		return 6
	return 4


## The place of an id within its rank: the order of the lists above, else the bank's own order.
func _warm_pos(id: String, k: int) -> int:
	var a: int = WARM_FIRST.find(id)
	if a >= 0:
		return a
	var b: int = WARM_SECOND.find(id)
	return b if b >= 0 else k


## Everything warm() would render, in the order the async warm-up wants it.
func warm_plan(with_extras: bool = true) -> Array:
	var all: Array = []
	for id in ids():
		all.append(id)
	if with_extras:
		for id in extra_ids():
			all.append(id)
	var order: Array = []
	for k in range(all.size()):
		order.append([warm_rank(String(all[k])), _warm_pos(String(all[k]), k), String(all[k])])
	order.sort()
	var ids_sorted: Array = []
	for o in order:
		ids_sorted.append(o[2])
	return ids_sorted


## The queue the run works through: each rank in turn, and within a rank the first variant of every sound, then the second of every sound,
## and so on, so every sound has one variant ready as early as possible (a cue for a variant not yet rendered plays another that is).
func warm_queue(with_extras: bool = true) -> Array:
	var plan: Array = warm_plan(with_extras)
	var q: Array = []
	var i: int = 0
	while i < plan.size():
		var r: int = warm_rank(String(plan[i]))
		var j: int = i
		var most: int = 1
		while j < plan.size() and warm_rank(String(plan[j])) == r:
			most = maxi(most, variants(String(plan[j])))
			j += 1
		for v in range(most):
			for k in range(i, j):
				if v < variants(String(plan[k])) and not _cache.has("%s#%d" % [plan[k], v]):
					q.append([String(plan[k]), v])
		i = j
	return q


## Queue that and start the frame-by-frame run (its first slice, here, renders the cheap common hits).
func warm_async_begin(with_extras: bool = true) -> void:
	_wq.append_array(warm_queue(with_extras))
	_boot_slice = true
	if not warming and not _wq.is_empty():
		Callable(self, "_warm_run").call()


## Queue these ids (every variant) behind what is already queued: the host's call for the ring's beds (AudioWorld.warm_beds), say.
func warm_ids_async(id_list: Array) -> void:
	for id in id_list:
		for v in range(variants(String(id))):
			if not _cache.has("%s#%d" % [id, v]):
				_wq.append([String(id), v])
	if not warming and not _wq.is_empty():
		Callable(self, "_warm_run").call()        # a coroutine: it runs until its first yield, then a frame at a time


## The budget for the next frame of the run: big while nothing is playing, 6 ms in play, a little more while cues wait for their sound.
func _pick_budget() -> int:
	var quiet: bool = warm_quiet == 1 or (warm_quiet < 0 and Time.get_ticks_msec() - last_ask_ms > quiet_after_ms)
	if quiet:
		return quiet_budget_us
	if deferred_n > 0:
		return pending_budget_us
	return play_budget_us


## A cue is waiting for this sound: render it next (sliced like the rest), ahead of the queue.
func warm_want(id: String, variant: int) -> void:
	var v: int = posmod(variant, variants(id))
	for k in range(_wq.size()):
		if _wq[k][0] == id and _wq[k][1] == v:
			_wq.remove_at(k)
			break
	_wq.push_front([id, v])


## Name a cue that was lost (debug): why is "late" (it would have played later than its own length), "timeout" or "overflow".
func note_skip(id: String, variant: int, why: String, late_ms: float) -> void:
	skipped += 1
	skipped_by_sound[id] = int(skipped_by_sound.get(id, 0)) + 1
	skipped_log.append({"sound": id, "variant": variant, "why": why, "late_ms": int(late_ms), "ms": Time.get_ticks_msec()})
	if skipped_log.size() > 64:
		skipped_log.pop_front()


## The lost cues by sound, most first, for a probe to print.
func skipped_report() -> String:
	var rows: Array = []
	for k in skipped_by_sound:
		rows.append([int(skipped_by_sound[k]), String(k)])
	rows.sort()
	rows.reverse()
	var parts: PackedStringArray = []
	for r in rows:
		parts.append("%s x%d" % [r[1], r[0]])
	return "skipped %d: %s (played late: %d)" % [skipped, ", ".join(parts), deferred_played]


func _warm_run() -> void:
	warming = true
	AudioSlice.on = true
	AudioSlice.budget_fn = Callable(self, "_pick_budget")
	AudioSlice.budget_us = boot_slice_us if _boot_slice else _pick_budget()
	_boot_slice = false
	AudioSlice.start_frame()
	while not _wq.is_empty():
		var q: Array = _wq.pop_front()
		await stream_a(q[0], q[1])
		if AudioSlice.due():
			await AudioSlice.next_frame()
	AudioSlice.on = false
	AudioSlice.budget_fn = Callable()
	warming = false
	warmed.emit()


## The recipe for an id, or an empty dictionary.
func _recipe(id: String) -> Dictionary:
	if id.begins_with("amb."):
		var bed: String = id.substr(4)
		if beam.get("beds", {}).has(bed):
			return beam.beds[bed]
		if snap.get("beds", {}).has(bed):
			return snap.beds[bed]
		return scene.get("beds", {}).get(bed, world.get("beds", {}).get(bed, {}))
	if id.begins_with("surf."):
		return world.get("sounds", {}).get(id, {})
	if id.begins_with("tear."):
		return tear.get("sounds", {}).get(id, {})
	if id.begins_with("drone."):
		return drones.get(id.substr(6), {})
	if id.begins_with("babble."):
		var b: PackedStringArray = id.split(".")
		if b.size() < 3 or not babble.get("voices", {}).has(b[1]):
			return {}
		if b.size() == 3:
			var bv: Dictionary = babble.voices[b[1]]
			if b[2] == "laugh":
				return {"variants": int(bv.laugh.variants)}
			if b[2] == "laugh_boom" and bv.has("laugh_boom"):
				return {"variants": int(bv.laugh_boom.variants)}
			if b[2] == "blip" and bv.has("blip"):
				return {"variants": 1}
			return {}
		if b.size() == 4 and babble.timbres.has(b[2]) and babble.syllables.has(b[3]):
			return {"variants": 1}
		return {}
	if id.begins_with("flash."):
		var p: PackedStringArray = id.split(".")
		if p.size() != 3 or not flashes.get("families", {}).has(p[2]):
			return {}
		return flashes.get("flashes", {}).get(p[1], {})
	if id.begins_with("voice."):
		var parts: PackedStringArray = id.split(".")
		if parts.size() < 3:
			return {}
		var voice: String = parts[1]
		var gesture: String = ".".join(parts.slice(2))
		return grunts.get("voices", {}).get(voice, {}).get("gestures", {}).get(gesture, {})
	if chunk_on() and chunk.get("sounds", {}).has(id):
		return chunk.sounds[id]
	return impacts.get("sounds", {}).get(id, scene.get("sounds", {}).get(id, beam.get("sounds", {}).get(id, snap.get("sounds", {}).get(id, horde.get("sounds", {}).get(id, {})))))
