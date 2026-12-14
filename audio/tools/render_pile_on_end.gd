extends SceneTree
## A listening clip for Orb (data/music.json pile_on_end): the end of a Pile-On run with the end sting off (the fight loop
## goes on under the run-over sound, as before), a pause, then the same with it on. Recorded off the game's own players on the
## engine's mixer, so the levels, the duck and the fade are the game's. The music is whatever a player would load (the
## placeholder unless there is a track of ours). From the repo root:
##   bash tools/godot-run.sh --path . --script res://audio/tools/render_pile_on_end.gd
## Writes two WAVs to OUT, unscaled: the level the game plays at default volumes (docs/audio/listening-clips.md).

const OUT := "res://docs/audio/pending/ko-taken-back/wav"
const RUNS: Array = [["pile-on-lost", "down", 2, 0.65], ["pile-on-won", "cleared", 1, 0.0]]      # file, the cue's word, horde.over, the music's heat

var bank: AudioBank
var cap: AudioEffectCapture
var bad: int = 0


func _initialize() -> void:
	bank = AudioBank.new()
	Engine.max_fps = 250                        # a headless loop would otherwise spin a whole core
	_run.call_deferred()


func wait(secs: float) -> void:
	await create_timer(secs).timeout


## What the Master put out over `secs`, mono, added to `into` (nothing is cleared, so two calls in a row are one take).
func record(secs: float, into: PackedFloat32Array) -> PackedFloat32Array:
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await process_frame
		var k: int = cap.get_frames_available()
		if k > 0:
			for v in cap.get_buffer(k):
				into.append((v.x + v.y) * 0.5)
	return into


func half(v: AudioVoices, run: Array, on: bool) -> PackedFloat32Array:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 41, {}, {"horde": true})
	var ac := AudioCues.new(bank)
	ac.scene.cfg.wind["enabled"] = false
	ac.reset(41)                                # the same draws in both halves
	ac.score.force = 1
	ac.score.cfg["pile_on_end"] = on
	var x: float = S.fighters[0].x
	for c in ac.consume(S, []):                 # the fight screen and the start sting
		v.play(c, x, 1.0)
	var heat := AudioCues.Cue.new()
	heat.music = {"intensity": float(run[3])}
	v.play(heat, x, 1.0)
	await wait(5.0)                             # past the start sting
	cap.clear_buffer()
	var lost0: int = cap.get_discarded_frames()   # the count runs from the start, and the waits between takes overflow it
	var t0: int = Time.get_ticks_usec()
	var take: PackedFloat32Array = await record(1.5, PackedFloat32Array())
	S.horde.over = int(run[2])
	var e := SimState.FxEvent.new()
	e.type = "cue"
	e.kind = "horde_over"
	e.text = String(run[1])
	e.actor = -1.0
	S.tick += 1
	for c in ac.consume(S, [e]):
		v.play(c, x, 1.0)
	take = await record(5.5, take)
	var ratio: float = float(take.size()) / (float(Time.get_ticks_usec() - t0) / 1.0e6 * AudioServer.get_mix_rate())
	if absf(ratio - 1.0) > 0.03 or cap.get_discarded_frames() > lost0:
		print("FAIL  the machine was too busy for a clean take (mixer at %.3f of the clock): run it again" % ratio)
		bad += 1
	print("  %s, sting %s: %d samples | %s" % [run[0], "on" if on else "off", take.size(), v.music.status()])
	SimCore.dispose(S)
	return take


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var v := AudioVoices.new(bank)
	root.add_child(v)
	await process_frame
	v.add_music()
	await process_frame
	for name in ["horde.wave", "horde.up", "horde.down", "arena.shift"]:      # made before the take, so none arrives late
		for i in range(bank.variants(name)):
			bank.stream(name, i)
	cap = AudioEffectCapture.new()
	cap.buffer_length = 4.0
	AudioServer.add_bus_effect(0, cap)
	var rate: int = int(AudioServer.get_mix_rate())
	for run in RUNS:
		var before: PackedFloat32Array = await half(v, run, false)
		await wait(2.0)
		var after: PackedFloat32Array = await half(v, run, true)
		await wait(2.0)
		var clip: PackedFloat32Array = before.duplicate()
		var gap := PackedFloat32Array()
		gap.resize(int(rate * 1.2))
		clip.append_array(gap)
		clip.append_array(after)
		var peak: float = 0.0
		for x in clip:
			peak = maxf(peak, absf(x))
		var path: String = "%s/%s.wav" % [OUT, run[0]]
		AudioDsp.to_wav(clip, rate).save_to_wav(ProjectSettings.globalize_path(path))
		print("  wrote %s (peak %.1f dB)" % [path, linear_to_db(maxf(peak, 1e-6))])
	quit(1 if bad > 0 else 0)
