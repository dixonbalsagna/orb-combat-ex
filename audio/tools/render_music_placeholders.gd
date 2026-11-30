extends SceneTree
## Writes the placeholder music (audio/music/placeholder/*.wav) that stands in until Orb's tracks are dropped in
## (docs/audio/music-system.md). All of it is our own: the hook is the project's (data/metal_ref.json, from our town-band
## sketch), every instrument is synthesised by our code (metal_sketch.gd, music_sketch.gd), nothing is sampled or quoted.
## The code was written by AI; no person played or heard it. A tool: it is not in the game. From the repo root:
##   bash tools/godot-run.sh --path . --script res://audio/tools/render_music_placeholders.gd
##
## Five files, mono, 22050 Hz, 16-bit:
##   menu           8 bars at 160: the hook on brass over a tuba oompah and a soft chug; bars 7 and 8 are the tuba's joke
##   fight          8 bars at 180: the gallop riff, bass and drums
##   fight_intense  the same 8 bars, in step with `fight`: double kick, the hook on twin leads, brass stabs, crashes
##   start          2 bars: a snare roll into one huge chord
##   end            3 bars at 150: the hook's rising fourths on brass, an oompah, one chord
## A loop wraps: a note still ringing at the end of the last bar is added to the start, so the seam is not a hole.

const RATE := 22050
const OUT := "res://audio/music/placeholder/"
const E := 40.0                       # the low E

var k: int = 0                        # a fresh seed for every noise hit


func _initialize() -> void:
	_run.call_deferred()


func _put(mix: PackedFloat32Array, buf: PackedFloat32Array, t: float, g: float, wrap: bool) -> void:
	var at: int = int(t * RATE)
	var n: int = mix.size()
	for i in range(buf.size()):
		var j: int = at + i
		if j >= n:
			if not wrap:
				return
			j -= n
		mix[j] += buf[i] * g


func _inst(mix: PackedFloat32Array, name: String, m: float, dur: float, vel: float, t: float, g: float, wrap: bool) -> void:
	k += 1
	_put(mix, MusicSketch._inst(name, m, dur, vel, RATE, k), t, g, wrap)


## One bar of the gallop: long-short-short on every beat, palm muted, with the bass under it.
func _gallop(mix: PackedFloat32Array, t0: float, beat: float, chords: Array, g_gtr: float, g_bass: float, wrap: bool) -> void:
	for half in range(2):
		var r: float = E + float(chords[half])
		for b in range(2):
			var tb: float = t0 + float(half * 2 + b) * beat
			for pos in [0.0, 0.5, 0.75]:
				k += 1
				_put(mix, MetalSketch._chug(r + 12.0 if pos == 0.0 else r, 0.2 * beat if pos > 0.0 else 0.45 * beat, RATE, k), tb + pos * beat, g_gtr, wrap)
		for j in range(4):
			_put(mix, MetalSketch._bass(r - 12.0, 0.4 * beat, RATE), t0 + (float(half * 4 + j)) * 0.5 * beat, g_bass, wrap)


func _beat_drums(mix: PackedFloat32Array, t0: float, beat: float, kick: float, snare: float, hat: float, wrap: bool) -> void:
	for b in range(4):
		var tb: float = t0 + float(b) * beat
		_put(mix, MetalSketch._kick(0.9, RATE), tb, kick, wrap)
		_put(mix, MetalSketch._kick(0.7, RATE), tb + 0.5 * beat, kick * 0.8, wrap)
		_inst(mix, "tick", 90.0, 0.08, 0.5, tb, hat, wrap)
		_inst(mix, "tick", 90.0, 0.08, 0.35, tb + 0.5 * beat, hat, wrap)
		if b % 2 == 1:
			_inst(mix, "snare", 70.0, 0.15, 1.0, tb, snare, wrap)


## The hook's notes (data/metal_ref.json `hook`: [bar, beat, midi, beats, harmony]) from its first bar, laid at `at_bar`.
func _hook(spec: Dictionary, mix: PackedFloat32Array, at_bar: int, beat: float, voice: String, g: float, harmony: float, octave: float, wrap: bool) -> void:
	var first: int = 99
	for n in spec.hook:
		first = mini(first, int(n[0]))
	for n in spec.hook:
		if int(n[0]) >= first + 2:
			continue      # the first two bars of the hook
		var t: float = float(int(n[0]) - first + at_bar) * 4.0 * beat + float(n[1]) * beat
		var d: float = float(n[3]) * beat
		if voice == "lead":
			_put(mix, MetalSketch._lead(float(n[2]) + octave, d, RATE), t, g, wrap)
			_put(mix, MetalSketch._lead(float(n[4]) + octave, d, RATE), t, g * harmony, wrap)
		else:
			_inst(mix, voice, float(n[2]) + octave, d, 0.9, t, g, wrap)
			if harmony > 0.0:
				_inst(mix, "trombone", float(n[4]) + octave - 12.0, d, 0.8, t, g * harmony, wrap)


func _oompah(mix: PackedFloat32Array, t0: float, beat: float, root: float, g: float, wrap: bool) -> void:
	for b in range(4):
		var tb: float = t0 + float(b) * beat
		if b % 2 == 0:
			_inst(mix, "tuba", root + (0.0 if b == 0 else 7.0), 0.45 * beat, 1.0, tb, g, wrap)
		else:
			for dm in [4.0, 7.0, 12.0]:
				_inst(mix, "trombone", root + 12.0 + dm, 0.35 * beat, 0.8, tb, g * 0.35, wrap)


func _blank(bars: int, beat: float) -> PackedFloat32Array:
	var m := PackedFloat32Array()
	m.resize(int(round(float(bars) * 4.0 * beat * RATE)))
	return m


func _save(name: String, mix: PackedFloat32Array, peak_db: float) -> void:
	AudioDsp.saturate(mix, 1.1)
	AudioDsp.normalize(mix, AudioDsp.db_to_lin(peak_db))
	var w: AudioStreamWAV = AudioDsp.to_wav(mix, RATE)
	var path: String = ProjectSettings.globalize_path(OUT + name + ".wav")
	var err: int = w.save_to_wav(path)
	var rms: float = AudioDsp.rms(mix)
	print("  %-14s %6.2f s  %4d KB  rms %.1f dBFS  %s" % [name, float(mix.size()) / RATE, mix.size() * 2 / 1024, linear_to_db(maxf(rms, 1e-6)), "ok" if err == OK else "FAILED %d" % err])


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var spec: Dictionary = AudioBank.load_json("res://audio/data/metal_ref.json")
	var prog: Array = [[0, 0], [0, -2], [5, 5], [7, 5], [0, 0], [0, -2], [5, 7], [-2, 0]]
	var t0: int = Time.get_ticks_msec()

	# the fight: two layers on the same grid
	var beat: float = 60.0 / 180.0
	var base := _blank(8, beat)
	var top := _blank(8, beat)
	for bar in range(8):
		var t: float = float(bar) * 4.0 * beat
		_gallop(base, t, beat, prog[bar], 1.4, 0.22, true)
		_beat_drums(base, t, beat, 0.38, 0.5, 0.14, true)
		for b in range(4):      # the intense layer's feet: the gaps of the gallop filled to sixteenths
			_put(top, MetalSketch._kick(0.7, RATE), t + (float(b) + 0.25) * beat, 0.45, true)
			_put(top, MetalSketch._kick(0.7, RATE), t + (float(b) + 0.75) * beat, 0.45, true)
		if bar % 4 == 0:
			_inst(top, "cymbal", 60.0, 1.0, 0.8, t, 0.35, true)
		if bar >= 4:
			for b in [0, 3]:
				for dm in [12.0, 19.0, 24.0]:
					_inst(top, "brass", E + float(prog[bar][0 if b == 0 else 1]) + dm, 0.4 * beat, 0.9, t + float(b) * beat, 0.16, true)
		if bar == 7:
			for j in range(8):
				_inst(top, "snare", 70.0, 0.12, 0.4 + 0.07 * float(j), t + (2.0 + 0.25 * float(j)) * beat, 0.4, true)
	_hook(spec, top, 0, beat, "lead", 0.34, 0.8, 0.0, true)
	_hook(spec, top, 2, beat, "lead", 0.34, 0.8, 0.0, true)
	_hook(spec, top, 4, beat, "lead", 0.3, 0.8, 12.0, true)
	_save("fight", base, -4.0)
	_save("fight_intense", top, -5.0)

	# the menu: the town band, and the joke
	beat = 60.0 / 160.0
	var menu := _blank(8, beat)
	for bar in range(6):
		var t: float = float(bar) * 4.0 * beat
		_oompah(menu, t, beat, E + float(prog[bar][0]), 0.45, true)
		for b in range(4):
			k += 1
			_put(menu, MetalSketch._chug(E + float(prog[bar][b / 2]), 0.18 * beat, RATE, k), t + float(b) * beat, 0.12, true)
			if b % 2 == 1:
				_inst(menu, "snare", 70.0, 0.12, 0.6, t + float(b) * beat, 0.22, true)
	for at in [0, 2, 4]:
		_hook(spec, menu, at, beat, "brass", 0.4, 0.5 if at == 4 else 0.0, 0.0, true)
	for bar in [6, 7]:
		var t: float = float(bar) * 4.0 * beat
		_oompah(menu, t, beat, E, 0.5, true)
		for b in range(4):
			_inst(menu, "snare", 70.0, 0.12, 0.4 + 0.1 * float(b), t + float(b) * beat, 0.2, true)
			_inst(menu, "snare", 70.0, 0.12, 0.35, t + (float(b) + 0.5) * beat, 0.14, true)
	_save("menu", menu, -5.0)

	# the start sting: a roll into the chord
	beat = 60.0 / 180.0
	var start := _blank(2, beat)
	for j in range(16):
		_inst(start, "snare", 70.0, 0.1, 0.3 + 0.04 * float(j), 0.25 * float(j) * beat, 0.5, false)
	k += 1
	_put(start, MetalSketch._chord(E, 2.6 * beat, RATE, k), 4.0 * beat, 0.6, false)
	_put(start, MetalSketch._bass(E - 12.0, 2.6 * beat, RATE), 4.0 * beat, 0.5, false)
	_put(start, MetalSketch._kick(1.0, RATE), 4.0 * beat, 0.8, false)
	_inst(start, "cymbal", 60.0, 1.0, 1.0, 4.0 * beat, 0.4, false)
	AudioDsp.fade(start, 0.002, 0.25, RATE)
	_save("start", start, -4.0)

	# the end sting: the fourths, an oompah, one chord
	beat = 60.0 / 150.0
	var fin := _blank(3, beat)
	var notes: Array = [[0.0, 59.0, 0.5], [0.5, 64.0, 0.5], [1.0, 69.0, 1.5], [3.0, 64.0, 0.5], [3.5, 69.0, 0.5]]
	for n in notes:
		_inst(fin, "brass", float(n[1]), float(n[2]) * beat, 1.0, float(n[0]) * beat, 0.5, false)
	_oompah(fin, 4.0 * beat, beat, E, 0.55, false)
	for dm in [24.0, 28.0, 31.0, 36.0]:
		_inst(fin, "brass", E + dm, 2.2 * beat, 0.9, 8.0 * beat, 0.28, false)
	k += 1
	_put(fin, MetalSketch._chord(E, 2.2 * beat, RATE, k), 8.0 * beat, 0.5, false)
	_put(fin, MetalSketch._kick(1.0, RATE), 8.0 * beat, 0.8, false)
	_inst(fin, "cymbal", 60.0, 1.0, 1.0, 8.0 * beat, 0.4, false)
	AudioDsp.fade(fin, 0.002, 0.5, RATE)
	_save("end", fin, -4.0)

	print("rendered in %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	quit(0)
